# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

Flutter 3.47.1 and Dart 3.13.1, with Flame 1.38.2 for the game client and AWS Blocks with TypeScript for backend structure. The same client also targets macOS desktop. Strands Agents with TypeScript and Claude Haiku 4.5 through Amazon Bedrock provide Jester's bounded strategic planning and optional post-run chronicles.

## Users

The primary users are friends playing a short local cooperative fantasy game together on one keyboard. A person playing alone receives Jester, an AI-managed second hero, so every run remains a two-hero team experience. Players enjoy medieval fantasy, D&D-style classes, short roguelite runs, team coordination, and score competition.

## Product Purpose

The game compresses a doomed fantasy castle siege into ten escalating bell phases. A team explores, rescues survivors, gathers resources, builds defenses, and defeats the Bell-Eater. Success means making meaningful preservation choices under time pressure, completing a readable 12–15 minute run, and wanting to return with a better route and team strategy.

## Positioning

Every run asks what deserves to survive when everything cannot. The score measures preservation and coordination rather than combat alone. The Bellmind adapts pressure fairly through authored threat budgets, while Jester acts as a bounded cooperative agent rather than a dialogue-only feature.

## Operating Context

Players choose **Play with a Friend** or **Play with Jester**, enter human member names and a shared team name, select both hero classes, and play with keyboard controls. Player names remain visible above heroes. Team identity, choices, saved inhabitants, score, and leaderboard placement carry into the post-run chronicle.

## Capabilities and Constraints

- Every run has exactly two active heroes.
- Friend Team mode uses two named humans on one keyboard.
- Jester Team mode uses one named human and the fixed AI name Jester.
- The human chooses Jester's class and may issue high-level orders.
- Frame-level gameplay must remain deterministic and responsive without network access.
- Jester's cloud strategist may act only at safe planning boundaries; local tactical fallback is always available.
- Friend Team and Jester Team scores use separate leaderboard categories.
- The game must remain playable offline with local scores.
- Global ranked identity, challenge seeds, submissions, verification, and leaderboards use AWS Blocks.
- No production deployment occurs without explicit approval.
- All shipping sprites, tiles, portraits, effects, glyphs, and audio are authored for this project.
- The first complete build targets web and macOS.

## Brand Commitments

- Product name: **The Last Bell of Blackkeep**.
- AI companion name: **Jester**; the name is reserved and cannot be changed.
- Adversarial director name: **Bellmind**.
- Final boss name: **Bell-Eater**.
- Tone: urgent medieval dark fantasy with courage, sacrifice, irreverent Jester personality, and no cynical sabotage.
- The game must not look like a generic AI-generated fantasy interface or stock asset-pack collage.

## Evidence on Hand

- Full game design: `../The-Last-Bell-of-Blackkeep-GDD.md`
- Executable build specification: `../blackkeep-build.spec.md`
- No third-party art, music, testimonials, player statistics, or commercial claims exist and none may be fabricated.

## Product Principles

1. Time is the resource; saving one thing means abandoning another.
2. Heroism is measured by preservation, not kill count alone.
3. Two-hero cooperation must create options unavailable to an isolated hero.
4. Adaptation must remain fair, bounded, visible, and explainable.
5. Runs are short, but route, class, oath, and team mastery create depth.

## Accessibility & Inclusion

The game requires full keyboard remapping, a keyboard-ghosting diagnostic and alternate layout, non-color player identification, scalable UI, reduced flash and screen shake, subtitles, independent audio controls, high-contrast interaction markers, and readable non-pixel fallback text. Human and team names must support inclusive characters within validated display limits.
