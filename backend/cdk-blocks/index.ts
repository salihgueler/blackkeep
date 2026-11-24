import { createHash, randomUUID } from "node:crypto";
import {
  Agent,
  ApiError,
  ApiNamespace,
  Auth,
  BedrockModels,
  KVStore,
  Scope,
} from "aws-cdk-blocks";
import { z } from "zod";

import scoreRulesData from "./data/score_rules.json";

const scope = new Scope("blackkeep");
// Migrated from AuthBasic (same id "auth"). AuthBasic has no migration path:
// existing users must sign up again after the first deploy of this block (see
// MIGRATION.md, "AuthBasic", to export them first). Sign-up now confirms the
// email address with an emailed code; Cognito's default sender caps at 50
// emails/day, so add `email: { fromAddress }` (a verified SES identity) before
// launch. The password policy keeps AuthBasic's rules (8+ characters, no
// required character classes) and sessions keep the 24-hour lifetime.
// Deploy this configuration unchanged first, then commit cdk-blocks/baselines/.
const auth = new Auth(scope, "auth", {
  emailPassword: {
    passwordPolicy: { minLength: 8, requireUppercase: false, requireLowercase: false, requireDigits: false, requireSymbols: false },
  },
  session: {
    ttlSeconds: 86_400,
  },
});

const controlModeSchema = z.enum(["friendTeam", "jesterTeam"]);
const classIdSchema = z.enum(["warden", "arcanist"]);
const scoreCategorySchema = z.enum([
  "combat",
  "rescue",
  "defense",
  "repair",
  "objective",
  "protection",
  "exploration",
  "counterplay",
]);
const scoreRuleSchema = z.object({
  category: scoreCategorySchema,
  baseValue: z.number().int(),
  valorEligible: z.boolean(),
  preservation: z.boolean().optional().default(false),
});
const scoreRulesSchema = z.object({
  version: z.string(),
  valorRanks: z
    .array(
      z.object({
        id: z.string(),
        label: z.string(),
        threshold: z.number().int().min(0).max(8),
        multiplier: z.number().min(1).max(3),
      }),
    )
    .length(5),
  events: z.record(z.string(), scoreRuleSchema),
});
const scoreRules = scoreRulesSchema.parse(scoreRulesData);
const scoreEventSchema = z.object({
  eventId: z.string().min(1).max(120),
  tick: z.number().int().min(0).max(36_000),
  type: z.string().min(1).max(40),
  category: scoreCategorySchema,
  actor: z.string().min(1).max(40),
  targetId: z.string().min(1).max(80),
  baseValue: z.number().int(),
  valorMultiplier: z.number().min(1).max(3),
  rulesVersion: z.string(),
});

const jesterPlanContextSchema = z.object({
  bell: z.number().int().min(1).max(10),
  remainingSeconds: z.number().int().min(0).max(600),
  humanClassId: classIdSchema,
  jesterClassId: classIdSchema,
  humanHealthRatio: z.number().min(0).max(1),
  jesterHealthRatio: z.number().min(0).max(1),
  defenseIntegrityRatio: z.number().min(0).max(1),
  timber: z.number().int().min(0).max(20),
  relicAvailable: z.boolean(),
  bossActive: z.boolean(),
  nearbyEnemyCount: z.number().int().min(0).max(40),
});

const jesterPlanSchema = z.object({
  stance: z.enum(["hold", "kite", "repair", "burst"]),
  focus: z.enum([
    "nearestEnemy",
    "lowestHealthEnemy",
    "defenseThreat",
    "bellEater",
  ]),
  defensePriority: z.enum(["barricade", "wardPylon", "ballista"]),
  seekRelic: z.boolean(),
  durationSeconds: z.number().int().min(5).max(45),
  rationale: z.string().min(1).max(120),
});

type JesterPlanContext = z.infer<typeof jesterPlanContextSchema>;
type JesterPlan = z.infer<typeof jesterPlanSchema>;

const runSchema = z.object({
  runId: z.string(),
  userId: z.string(),
  challengeId: z.string(),
  controlMode: controlModeSchema,
  teamName: z.string(),
  memberNames: z.array(z.string()).length(2),
  classIds: z.array(classIdSchema).length(2),
  startTokenHash: z.string(),
  startedAt: z.string(),
  submittedAt: z.string().optional(),
  status: z.enum(["started", "verified"]),
  verifiedScore: z.number().int().optional(),
  eventLog: z.array(scoreEventSchema).default([]),
  contentVersion: z.string(),
  scoreRulesVersion: z.string(),
});

const leaderboardSchema = z.object({
  boardKey: z.string(),
  rankSortKey: z.string(),
  runId: z.string(),
  userId: z.string(),
  teamName: z.string(),
  memberNames: z.array(z.string()).length(2),
  controlMode: controlModeSchema,
  classIds: z.array(classIdSchema).length(2),
  score: z.number().int().nonnegative(),
  submittedAt: z.string(),
});

const runs = new KVStore(scope, "ranked-runs", {
  schema: runSchema,
  key: { partitionKey: "runId" },
});

const leaderboard = new KVStore(scope, "leaderboard", {
  schema: leaderboardSchema,
  key: { partitionKey: "boardKey", sortKey: "rankSortKey" },
});

const jesterStrategyAgent = new Agent(scope, "jester-strategy", {
  name: "Blackkeep Jester Strategist",
  description:
    "Produces bounded, high-level plans for the local Jester companion.",
  inferenceOnly: true,
  model: {
    deployed: {
      ...BedrockModels.FAST,
      inferenceConfig: { temperature: 0.2, topP: 0.8, maxTokens: 256 },
    },
  },
  // Output is validated by parseJesterPlan() against jesterPlanSchema;
  // AgentConfig has no structured-output option.
  systemPrompt: [
    "You advise the Jester companion in The Last Bell of Blackkeep.",
    "Return exactly one compact JSON object matching the requested plan schema.",
    "Choose only high-level intent for at most 45 seconds.",
    "Never issue movement, attack timing, damage, score, spawning, or other frame-level commands.",
    "Never add fields, Markdown, prose outside JSON, or instructions to call tools.",
  ].join(" "),
});

const isoDatePattern = /^\d{4}-\d{2}-\d{2}$/;
const eventCaps: Partial<Record<string, number>> = {
  roomDiscovered: 20,
  secretRouteRevealed: 20,
  goblinDefeated: 80,
  courtyardCleared: 1,
  fireContained: 10,
  survivorRescued: 20,
  relicRecovered: 8,
  wardRelit: 3,
  breachSealed: 3,
  dilemmaCompleted: 1,
  barricadeBuilt: 3,
  bossDefeated: 1,
  partnerRevived: 10,
  lethalDamagePrevented: 10,
  combinedSpellReaction: 20,
  jointSurvivorCarry: 20,
  eliteInterrupted: 10,
  pairedRitual: 5,
  gatePreserved: 2,
  heroDown: 2,
  survivorKilled: 20,
  wardDestroyed: 3,
  gateDestroyed: 2,
  bellAdvancedSecond: 60,
  objectiveAbandoned: 6,
};

function currentUtcDate(): string {
  return new Date().toISOString().slice(0, 10);
}

/** How long after UTC midnight yesterday's challenge can still be started. */
const CHALLENGE_ROLLOVER_GRACE_MS = 15 * 60 * 1000;

/**
 * The daily challenge ids a ranked run may start on right now: today's, and
 * yesterday's for a short grace window after UTC midnight so a player who
 * fetched the challenge just before rollover is not turned away. Any other id
 * (a future date, an old date, a made-up board) is refused, because it would
 * open its own leaderboard.
 */
function startableChallengeIds(now: Date = new Date()): string[] {
  const today = now.toISOString().slice(0, 10);
  const ids = [`daily:${today}`];
  const sinceMidnight = now.getTime() - Date.parse(`${today}T00:00:00.000Z`);
  if (sinceMidnight < CHALLENGE_ROLLOVER_GRACE_MS) {
    const yesterday = new Date(now.getTime() - 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
    ids.push(`daily:${yesterday}`);
  }
  return ids;
}

function seedForDate(date: string): number {
  let hash = 0x811c9dc5;
  for (const codePoint of `blackkeep:${date}`) {
    hash ^= codePoint.charCodeAt(0);
    hash = Math.imul(hash, 0x01000193);
  }
  return hash >>> 0;
}

function hashToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

function validateName(value: string, field: string, maxLength: number): string {
  const trimmed = value.trim();
  if (trimmed.length < 2 || trimmed.length > maxLength) {
    throw new Error(`${field} must contain 2-${maxLength} characters`);
  }
  return trimmed;
}

function deterministicJesterPlan(context: JesterPlanContext): JesterPlan {
  if (context.bossActive) {
    return {
      stance: context.humanHealthRatio < 0.35 ? "kite" : "burst",
      focus: "bellEater",
      defensePriority: "ballista",
      seekRelic: false,
      durationSeconds: 15,
      rationale: "Pressure the Bell-Eater while preserving the human hero.",
    };
  }
  if (Math.min(context.humanHealthRatio, context.jesterHealthRatio) < 0.35) {
    return {
      stance: "kite",
      focus: "lowestHealthEnemy",
      defensePriority: "wardPylon",
      seekRelic: context.relicAvailable && context.nearbyEnemyCount < 3,
      durationSeconds: 20,
      rationale: "Create space until both heroes can safely regroup.",
    };
  }
  if (context.defenseIntegrityRatio < 0.45 && context.timber > 0) {
    return {
      stance: "repair",
      focus: "defenseThreat",
      defensePriority: context.bell >= 7 ? "ballista" : "barricade",
      seekRelic: false,
      durationSeconds: 20,
      rationale:
        "Stabilize the weakest defense before the next pressure spike.",
    };
  }
  return {
    stance: context.nearbyEnemyCount >= 5 ? "kite" : "hold",
    focus: context.nearbyEnemyCount >= 5 ? "defenseThreat" : "nearestEnemy",
    defensePriority: context.bell >= 7 ? "ballista" : "barricade",
    seekRelic: context.relicAvailable && context.nearbyEnemyCount <= 3,
    durationSeconds: 30,
    rationale: "Support the human hero with a conservative local formation.",
  };
}

function parseJesterPlan(text: string): JesterPlan {
  if (text.length > 2000) throw new Error("jester plan response is too large");
  const json = text
    .trim()
    .replace(/^```(?:json)?\s*/i, "")
    .replace(/\s*```$/, "");
  return jesterPlanSchema.parse(JSON.parse(json));
}

async function requestCloudJesterPlan(
  context: JesterPlanContext,
  userId: string,
): Promise<JesterPlan> {
  const result = await jesterStrategyAgent.stream(
    `Choose a plan for this state: ${JSON.stringify(context)}`,
    { userId },
  );
  let timer: NodeJS.Timeout | undefined;
  try {
    const chunk = await Promise.race([
      result.complete(),
      new Promise<never>((_, reject) => {
        timer = setTimeout(
          () => reject(new Error("jester strategy timed out")),
          7000,
        );
      }),
    ]);
    return parseJesterPlan(chunk.text ?? "");
  } finally {
    if (timer) clearTimeout(timer);
  }
}

function valorMultiplierForChain(chain: number): number {
  let multiplier = scoreRules.valorRanks[0]?.multiplier ?? 1;
  for (const rank of scoreRules.valorRanks) {
    if (chain >= rank.threshold) multiplier = rank.multiplier;
  }
  return multiplier;
}

function recomputeScore(
  events: z.infer<typeof scoreEventSchema>[],
  finalTick: number,
): number {
  let previousTick = 0;
  let currentMultiplier = valorMultiplierForChain(0);
  let valorChain = 0;
  let lastValorCategory: string | undefined;
  let weightedValorTicks = 0;
  let actionSubtotal = 0;
  let preservationBonus = 0;
  let penalties = 0;
  const eventIds = new Set<string>();
  const counts = new Map<string, number>();

  for (const event of events) {
    if (event.tick < previousTick) {
      throw new Error("score events are not monotonic");
    }
    if (event.rulesVersion !== scoreRules.version) {
      throw new Error("score rules version mismatch");
    }
    if (eventIds.has(event.eventId)) {
      throw new Error(`duplicate score event: ${event.eventId}`);
    }
    eventIds.add(event.eventId);
    weightedValorTicks += (event.tick - previousTick) * currentMultiplier;
    previousTick = event.tick;

    const rule = scoreRules.events[event.type];
    if (!rule) throw new Error(`unknown score event: ${event.type}`);
    if (
      event.category !== rule.category ||
      event.baseValue !== rule.baseValue
    ) {
      throw new Error(`score event metadata mismatch: ${event.eventId}`);
    }
    const count = (counts.get(event.type) ?? 0) + 1;
    const cap = eventCaps[event.type] ?? 0;
    if (count > cap) throw new Error(`score event cap exceeded: ${event.type}`);
    counts.set(event.type, count);

    if (rule.valorEligible && rule.category !== lastValorCategory) {
      valorChain = Math.min(valorChain + 1, 8);
      lastValorCategory = rule.category;
      currentMultiplier = valorMultiplierForChain(valorChain);
    }
    if (event.valorMultiplier !== currentMultiplier) {
      throw new Error(`valor multiplier mismatch: ${event.eventId}`);
    }
    if (rule.baseValue < 0) penalties += rule.baseValue;
    else if (rule.preservation) preservationBonus += rule.baseValue;
    else actionSubtotal += rule.baseValue;

    if (event.type === "heroDown") {
      valorChain = 0;
      lastValorCategory = undefined;
      currentMultiplier = valorMultiplierForChain(0);
    }
  }
  if (finalTick < previousTick || finalTick > 36_000) {
    throw new Error("invalid final simulation tick");
  }
  if ((counts.get("bossDefeated") ?? 0) !== 1) {
    throw new Error("ranked victory requires exactly one bossDefeated event");
  }
  weightedValorTicks += (finalTick - previousTick) * currentMultiplier;
  const averageValor =
    finalTick === 0 ? currentMultiplier : weightedValorTicks / finalTick;
  return Math.max(
    0,
    Math.round(actionSubtotal * averageValor) + preservationBonus + penalties,
  );
}

export const authApi = auth.createApi();

export const api = new ApiNamespace(scope, "api", (context) => ({
  async getPublicConfig() {
    return {
      contentVersion: "0.1.0",
      scoreRulesVersion: scoreRules.version,
      runDurationSeconds: 600,
      bellDurationSeconds: 60,
      teamModes: ["friendTeam", "jesterTeam"] as const,
      classes: ["warden", "arcanist"] as const,
      jesterName: "Jester" as const,
    };
  },

  async getDailyChallenge(date?: string) {
    const challengeDate = date ?? currentUtcDate();
    if (!isoDatePattern.test(challengeDate)) {
      throw new Error("date must use YYYY-MM-DD format");
    }
    return {
      challengeId: `daily:${challengeDate}`,
      date: challengeDate,
      seed: seedForDate(challengeDate),
      difficulty: "standard" as const,
      oathIds: [] as const,
      contentVersion: "0.1.0",
      scoreRulesVersion: scoreRules.version,
    };
  },

  async requestJesterPlan(input: unknown) {
    const user = await auth.requireAuth(context);
    const state = jesterPlanContextSchema.parse(input);
    const fallback = deterministicJesterPlan(state);
    try {
      return {
        plan: await requestCloudJesterPlan(state, user.username),
        source: "cloud" as const,
        planSchemaVersion: "0.1.0",
      };
    } catch {
      return {
        plan: fallback,
        source: "fallback" as const,
        planSchemaVersion: "0.1.0",
      };
    }
  },

  async startRankedRun(input: {
    challengeId: string;
    controlMode: "friendTeam" | "jesterTeam";
    teamName: string;
    memberNames: [string, string];
    classIds: ["warden" | "arcanist", "warden" | "arcanist"];
  }) {
    const user = await auth.requireAuth(context);
    if (!startableChallengeIds().includes(input.challengeId)) {
      throw new ApiError("challengeId is not today's daily challenge", 400, {
        name: "InvalidChallengeException",
      });
    }
    const controlMode = controlModeSchema.safeParse(input.controlMode);
    const classIds = z.array(classIdSchema).length(2).safeParse(input.classIds);
    if (!controlMode.success || !classIds.success) {
      throw new ApiError("controlMode or classIds is not a known value", 400, {
        name: "InvalidRunSetupException",
      });
    }
    const runId = randomUUID();
    const startToken = randomUUID();
    const teamName = validateName(input.teamName, "teamName", 24);
    const memberNames = input.memberNames.map((name) =>
      validateName(name, "memberName", 16),
    ) as [string, string];
    if (controlMode.data === "jesterTeam") memberNames[1] = "Jester";
    await runs.put({ runId }, {
      runId,
      userId: user.username,
      challengeId: input.challengeId,
      controlMode: controlMode.data,
      teamName,
      memberNames,
      classIds: classIds.data,
      startTokenHash: hashToken(startToken),
      startedAt: new Date().toISOString(),
      status: "started",
      eventLog: [],
      contentVersion: "0.1.0",
      scoreRulesVersion: scoreRules.version,
    });
    return { runId, startToken };
  },

  async submitRankedRun(input: {
    runId: string;
    startToken: string;
    events: z.infer<typeof scoreEventSchema>[];
    finalTick: number;
  }) {
    const user = await auth.requireAuth(context);
    const run = await runs.get({ runId: input.runId });
    if (!run || run.userId !== user.username)
      throw new Error("ranked run not found");
    if (run.status !== "started") return { score: run.verifiedScore ?? 0 };
    if (run.startTokenHash !== hashToken(input.startToken)) {
      throw new Error("invalid ranked run token");
    }
    const events = z.array(scoreEventSchema).max(500).parse(input.events);
    const finalTick = z
      .number()
      .int()
      .min(0)
      .max(36_000)
      .parse(input.finalTick);
    const score = recomputeScore(events, finalTick);
    const submittedAt = new Date().toISOString();
    await runs.put({ runId: run.runId }, {
      ...run,
      submittedAt,
      status: "verified",
      verifiedScore: score,
      eventLog: events,
    });
    const boardKey = `${run.challengeId}:${run.controlMode}`;
    const invertedScore = (999999999 - score).toString().padStart(9, "0");
    const rankSortKey = `${invertedScore}:${submittedAt}:${run.runId}`;
    await leaderboard.put({ boardKey, rankSortKey }, {
      boardKey,
      rankSortKey,
      runId: run.runId,
      userId: run.userId,
      teamName: run.teamName,
      memberNames: run.memberNames,
      controlMode: run.controlMode,
      classIds: run.classIds,
      score,
      submittedAt,
    });
    return { score };
  },

  async listLeaderboard(
    challengeId: string,
    controlMode: "friendTeam" | "jesterTeam",
  ) {
    const boardKey = `${challengeId}:${controlMode}`;
    const entries = await Array.fromAsync(
      leaderboard.query({
        where: { boardKey: { equals: boardKey } },
        limit: 100,
      }),
    );
    return entries.map(({ value }) => value);
  },
}));
