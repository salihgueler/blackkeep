import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app/team_identity.dart';

class LocalScoreEntry {
  const LocalScoreEntry({
    required this.teamName,
    required this.memberNames,
    required this.mode,
    required this.score,
    required this.completedAt,
  });

  final String teamName;
  final List<String> memberNames;
  final TeamMode mode;
  final int score;
  final DateTime completedAt;

  Map<String, Object> toJson() => <String, Object>{
    'teamName': teamName,
    'memberNames': memberNames,
    'mode': mode.name,
    'score': score,
    'completedAt': completedAt.toUtc().toIso8601String(),
  };

  static LocalScoreEntry fromJson(Map<String, Object?> json) {
    return LocalScoreEntry(
      teamName: json['teamName']! as String,
      memberNames: (json['memberNames']! as List<Object?>).cast<String>(),
      mode: TeamMode.values.byName(json['mode']! as String),
      score: json['score']! as int,
      completedAt: DateTime.parse(json['completedAt']! as String),
    );
  }
}

class LocalLeaderboardRepository {
  LocalLeaderboardRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const int maximumEntries = 100;
  final SharedPreferencesAsync _preferences;

  Future<List<LocalScoreEntry>> load(TeamMode mode) async {
    final encoded = await _preferences.getString(_key(mode));
    if (encoded == null || encoded.isEmpty) return <LocalScoreEntry>[];
    try {
      final rows = jsonDecode(encoded) as List<Object?>;
      return rows
          .cast<Map<String, Object?>>()
          .map(LocalScoreEntry.fromJson)
          .toList(growable: false);
    } on FormatException {
      await _preferences.remove(_key(mode));
      return <LocalScoreEntry>[];
    } on TypeError {
      await _preferences.remove(_key(mode));
      return <LocalScoreEntry>[];
    }
  }

  Future<int> save(LocalScoreEntry entry) async {
    final scores = <LocalScoreEntry>[...await load(entry.mode), entry]
      ..sort((a, b) {
        final scoreOrder = b.score.compareTo(a.score);
        if (scoreOrder != 0) return scoreOrder;
        return a.completedAt.compareTo(b.completedAt);
      });
    final retained = scores.take(maximumEntries).toList(growable: false);
    await _preferences.setString(
      _key(entry.mode),
      jsonEncode(retained.map((row) => row.toJson()).toList(growable: false)),
    );
    return retained.indexWhere((row) => identical(row, entry)) + 1;
  }

  String _key(TeamMode mode) => 'blackkeep.leaderboard.${mode.name}.v1';
}
