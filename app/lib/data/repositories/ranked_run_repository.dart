import '../../app/team_identity.dart';
import '../../game/session/run_score.dart';
import '../services/blackkeep_backend_service.dart';

class RankedRunSession {
  const RankedRunSession({required this.challengeId, required this.remote});

  final String challengeId;
  final RankedRunStart remote;
}

class RankedSubmissionResult {
  const RankedSubmissionResult({required this.localScore, this.verifiedScore});

  final int localScore;
  final int? verifiedScore;

  bool get isVerified => verifiedScore != null;
}

class RankedRunRepository {
  const RankedRunRepository({required this.service});

  final BlackkeepBackendService service;

  Future<RankedRunSession?> tryStart({
    required String challengeId,
    required TeamDraft team,
  }) async {
    try {
      final remote = await service.startRankedRun(
        challengeId: challengeId,
        controlMode: _modeId(team.mode),
        teamName: team.teamName,
        memberNames: <String>[team.playerOneName, team.playerTwoName],
        classIds: <String>[team.playerOneClass.name, team.playerTwoClass.name],
      );
      return RankedRunSession(challengeId: challengeId, remote: remote);
    } on BackendNotConfiguredException {
      return null;
    } on BackendTransportException {
      return null;
    }
  }

  Future<RankedSubmissionResult> submit({
    required RankedRunSession? session,
    required List<RunScoreEvent> events,
    required int finalTick,
    required int localScore,
  }) async {
    if (session == null) {
      return RankedSubmissionResult(localScore: localScore);
    }
    try {
      final verified = await service.submitRankedRun(
        run: session.remote,
        events: events.map((event) => event.toJson()).toList(growable: false),
        finalTick: finalTick,
      );
      return RankedSubmissionResult(
        localScore: localScore,
        verifiedScore: verified,
      );
    } on BackendTransportException {
      return RankedSubmissionResult(localScore: localScore);
    }
  }

  Future<List<RemoteLeaderboardEntry>> tryListLeaderboard({
    required String challengeId,
    required TeamMode mode,
  }) async {
    try {
      return await service.listLeaderboard(
        challengeId: challengeId,
        controlMode: _modeId(mode),
      );
    } on BackendNotConfiguredException {
      return const <RemoteLeaderboardEntry>[];
    } on BackendTransportException {
      return const <RemoteLeaderboardEntry>[];
    }
  }

  String _modeId(TeamMode mode) => switch (mode) {
    TeamMode.friend => 'friendTeam',
    TeamMode.jester => 'jesterTeam',
  };
}
