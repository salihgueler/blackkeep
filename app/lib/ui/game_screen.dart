import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/blackkeep_theme.dart';
import '../app/team_identity.dart';
import '../game/blackkeep_game.dart';
import '../data/repositories/ranked_run_repository.dart';
import '../data/services/blackkeep_backend_service.dart';
import '../game/session/run_hud_state.dart';
import '../persistence/local_leaderboard_repository.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    required this.draft,
    required this.rankedRepository,
    required this.rankedSession,
    super.key,
  });

  final TeamDraft draft;
  final RankedRunRepository rankedRepository;
  final RankedRunSession? rankedSession;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final BlackkeepGame _game;
  late final FocusNode _gameFocus;
  final LocalLeaderboardRepository _leaderboard = LocalLeaderboardRepository();
  bool _scoreSaved = false;
  bool _submitting = false;
  RankedSubmissionResult? _submission;
  int? _localRank;
  int? _globalRank;
  String? _verificationError;

  @override
  void initState() {
    super.initState();
    _game = BlackkeepGame(draft: widget.draft);
    _gameFocus = FocusNode(debugLabel: 'Blackkeep gameplay');
    _game.hudState.addListener(_onHudChanged);
  }

  Future<void> _saveVictory(RunHudState state) async {
    _game.pauseEngine();
    if (mounted) setState(() => _submitting = true);
    final localRank = await _leaderboard.save(
      LocalScoreEntry(
        teamName: widget.draft.teamName,
        memberNames: <String>[
          widget.draft.playerOneName,
          widget.draft.playerTwoName,
        ],
        mode: widget.draft.mode,
        score: state.score,
        completedAt: DateTime.now(),
      ),
    );

    RankedSubmissionResult? submission;
    int? globalRank;
    String? verificationError;
    try {
      submission = await widget.rankedRepository.submit(
        session: widget.rankedSession,
        events: _game.scoreEvents,
        finalTick: _game.simulationTick,
        localScore: state.score,
      );
      if (submission.isVerified && widget.rankedSession != null) {
        final entries = await widget.rankedRepository.tryListLeaderboard(
          challengeId: widget.rankedSession!.challengeId,
          mode: widget.draft.mode,
        );
        final index = entries.indexWhere(
          (entry) => entry.runId == widget.rankedSession!.remote.runId,
        );
        if (index >= 0) globalRank = index + 1;
      }
    } on BackendRpcException catch (error) {
      verificationError = error.message;
    }
    if (!mounted) return;
    setState(() {
      _localRank = localRank;
      _submission = submission;
      _globalRank = globalRank;
      _verificationError = verificationError;
      _submitting = false;
    });
  }

  void _onHudChanged() {
    final state = _game.hudState.value;
    if (!state.victory || _scoreSaved) return;
    _scoreSaved = true;
    _saveVictory(state);
  }

  @override
  void dispose() {
    _game.hudState.removeListener(_onHudChanged);
    _game.dispose();
    _gameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: GameWidget<BlackkeepGame>(
                game: _game,
                focusNode: _gameFocus,
                autofocus: true,
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ValueListenableBuilder<RunHudState>(
                  valueListenable: _game.hudState,
                  builder: (context, state, child) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _IronButton(
                        label: 'ROSTER',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      _HudPlaque(
                        teamName: widget.draft.teamName,
                        mode: widget.draft.mode,
                        state: state,
                      ),
                      const Spacer(),
                      _BellPlaque(state: state),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: IgnorePointer(
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: BlackkeepColors.deepStone.withValues(alpha: 0.82),
                      border: Border.all(color: BlackkeepColors.iron),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      child: Text(
                        widget.draft.mode == TeamMode.friend
                            ? '${widget.draft.playerOneName}: WASD · F ATTACK · R/E/Q DEFENSES  ·  ${widget.draft.playerTwoName}: ARROWS · K ATTACK · O/I/U DEFENSES'
                            : '${widget.draft.playerOneName}: WASD · F ATTACK · R BARRICADE · E BALLISTA · Q WARD  ·  JESTER: LOCAL TACTICS',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: BlackkeepColors.parchment,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.75,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: ValueListenableBuilder<RunHudState>(
                valueListenable: _game.hudState,
                builder: (context, state, child) {
                  if (!state.victory) return const SizedBox.shrink();
                  return _VictoryResults(
                    draft: widget.draft,
                    state: state,
                    submitting: _submitting,
                    submission: _submission,
                    localRank: _localRank,
                    globalRank: _globalRank,
                    verificationError: _verificationError,
                    onReturn: () => Navigator.of(context).pop(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VictoryResults extends StatelessWidget {
  const _VictoryResults({
    required this.draft,
    required this.state,
    required this.submitting,
    required this.submission,
    required this.localRank,
    required this.globalRank,
    required this.verificationError,
    required this.onReturn,
  });

  final TeamDraft draft;
  final RunHudState state;
  final bool submitting;
  final RankedSubmissionResult? submission;
  final int? localRank;
  final int? globalRank;
  final String? verificationError;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final verified = submission?.isVerified ?? false;
    final status = submitting
        ? 'THE HALL IS VERIFYING YOUR RUN…'
        : verificationError != null
        ? 'VERIFICATION REFUSED · $verificationError'
        : verified
        ? globalRank == null
              ? 'VERIFIED FOR THE GLOBAL HALL'
              : 'VERIFIED · GLOBAL RANK #$globalRank'
        : 'LOCAL CHRONICLE · UNRANKED';
    return ColoredBox(
      color: BlackkeepColors.deepStone.withValues(alpha: 0.90),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Semantics(
              liveRegion: true,
              namesRoute: true,
              label: 'Victory results',
              child: Container(
                constraints: const BoxConstraints(maxWidth: 560),
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: BlackkeepColors.slate,
                  border: Border.all(color: BlackkeepColors.candle, width: 2),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0xAA000000),
                      offset: Offset(0, 12),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'THE BELL-EATER IS SILENT',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${draft.teamName.toUpperCase()} · ${draft.playerOneName.toUpperCase()} & ${draft.playerTwoName.toUpperCase()}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: BlackkeepColors.brass,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      state.score.toString(),
                      style: const TextStyle(
                        color: BlackkeepColors.candle,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        height: 1,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'VALOR ${state.valorRank} · LOCAL RANK ${localRank == null ? '—' : '#$localRank'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: BlackkeepColors.parchment,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BlackkeepColors.deepStone,
                        border: Border.all(
                          color: verified
                              ? BlackkeepColors.ward
                              : verificationError != null
                              ? BlackkeepColors.fire
                              : BlackkeepColors.iron,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        status,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: verified
                              ? BlackkeepColors.ward
                              : verificationError != null
                              ? BlackkeepColors.fire
                              : BlackkeepColors.bone,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: submitting ? null : onReturn,
                      child: const Text('RETURN TO THE SEALED ROSTER'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IronButton extends StatelessWidget {
  const _IronButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: BlackkeepColors.bone,
        backgroundColor: BlackkeepColors.deepStone.withValues(alpha: 0.84),
        side: const BorderSide(color: BlackkeepColors.brass),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      child: Text(label),
    );
  }
}

class _HudPlaque extends StatelessWidget {
  const _HudPlaque({
    required this.teamName,
    required this.mode,
    required this.state,
  });

  final String teamName;
  final TeamMode mode;
  final RunHudState state;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BlackkeepColors.deepStone.withValues(alpha: 0.90),
        border: Border.all(color: BlackkeepColors.brass),
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              teamName.toUpperCase(),
              style: const TextStyle(
                color: BlackkeepColors.bone,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              mode == TeamMode.friend
                  ? 'FRIEND TEAM · SCORE ${state.score}'
                  : 'JESTER TEAM · ${state.jesterStance} · SCORE ${state.score}',
              style: const TextStyle(
                color: BlackkeepColors.brass,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              state.objective.toUpperCase(),
              style: const TextStyle(
                color: BlackkeepColors.parchment,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'HP ${state.playerOneHealth}/5 · HP ${state.playerTwoHealth}/5 · VALOR ${state.valorRank} · TIMBER ${state.timber} · IRON ${state.iron} · AETHER ${state.aether} · DEFENSES ${state.structuresBuilt} · RELIC ${state.relicName}',
              style: const TextStyle(
                color: BlackkeepColors.ward,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.65,
              ),
            ),
            if (state.bossActive || state.victory) ...[
              const SizedBox(height: 4),
              Text(
                state.victory
                    ? 'VICTORY · THE BELL-EATER IS SILENT'
                    : 'BELL-EATER ${state.bossHealth}/20',
                style: TextStyle(
                  color: state.victory
                      ? BlackkeepColors.candle
                      : BlackkeepColors.fire,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BellPlaque extends StatelessWidget {
  const _BellPlaque({required this.state});

  final RunHudState state;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BlackkeepColors.oxblood,
        border: Border.all(color: BlackkeepColors.candle),
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          'BELL ${state.bellRoman} · ${state.formattedTime}',
          style: const TextStyle(
            color: BlackkeepColors.bone,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
