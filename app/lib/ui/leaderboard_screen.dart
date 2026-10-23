import 'package:flutter/material.dart';

import '../app/blackkeep_theme.dart';
import '../app/team_identity.dart';
import '../persistence/local_leaderboard_repository.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final LocalLeaderboardRepository _repository = LocalLeaderboardRepository();
  TeamMode _mode = TeamMode.jester;
  late Future<List<LocalScoreEntry>> _scores = _repository.load(_mode);

  void _selectMode(TeamMode mode) {
    setState(() {
      _mode = mode;
      _scores = _repository.load(mode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: BlackkeepColors.bone,
                          side: const BorderSide(color: BlackkeepColors.brass),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        child: const Text('RETURN'),
                      ),
                      const Spacer(),
                      Text(
                        'THE HALL OF BELLS',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const Spacer(),
                      const SizedBox(width: 88),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'The keep remembers the companies that survived its final toll.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeButton(
                          label: 'FRIEND TEAMS',
                          selected: _mode == TeamMode.friend,
                          onPressed: () => _selectMode(TeamMode.friend),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeButton(
                          label: 'JESTER TEAMS',
                          selected: _mode == TeamMode.jester,
                          onPressed: () => _selectMode(TeamMode.jester),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: FutureBuilder<List<LocalScoreEntry>>(
                      future: _scores,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: BlackkeepColors.candle,
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return _MessagePanel(
                            title: 'THE RECORDS COULD NOT BE READ',
                            body: 'Return and try opening the Hall again.',
                            color: BlackkeepColors.fire,
                          );
                        }
                        final scores = snapshot.data ?? <LocalScoreEntry>[];
                        if (scores.isEmpty) {
                          return const _MessagePanel(
                            title: 'NO COMPANY HAS ANSWERED THIS BELL',
                            body: 'Complete a victorious run to carve the first name.',
                            color: BlackkeepColors.brass,
                          );
                        }
                        return ListView.separated(
                          itemCount: scores.length,
                          separatorBuilder: (context, index) => const Divider(
                            color: BlackkeepColors.iron,
                            height: 1,
                          ),
                          itemBuilder: (context, index) {
                            return _ScoreRow(
                              rank: index + 1,
                              entry: scores[index],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected
            ? BlackkeepColors.deepStone
            : BlackkeepColors.bone,
        backgroundColor: selected
            ? BlackkeepColors.candle
            : BlackkeepColors.slate,
        side: BorderSide(
          color: selected ? BlackkeepColors.candle : BlackkeepColors.iron,
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      child: Text(label),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.rank, required this.entry});

  final int rank;
  final LocalScoreEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              rank.toString().padLeft(2, '0'),
              style: const TextStyle(
                color: BlackkeepColors.brass,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.teamName.toUpperCase(),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 3),
                Text(
                  entry.memberNames.join(' + '),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Text(
            entry.score.toString(),
            style: const TextStyle(
              color: BlackkeepColors.candle,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.title,
    required this.body,
    required this.color,
  });

  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: BlackkeepColors.slate,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
