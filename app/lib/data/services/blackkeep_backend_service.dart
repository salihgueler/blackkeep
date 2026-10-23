import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'blackkeep_http_client.dart';

class BackendNotConfiguredException implements Exception {
  const BackendNotConfiguredException();

  @override
  String toString() => 'Blackkeep backend endpoint is not configured';
}

class BackendTransportException implements Exception {
  const BackendTransportException(this.message);

  final String message;

  @override
  String toString() => 'Blackkeep backend transport failed: $message';
}

class BackendRpcException implements Exception {
  const BackendRpcException({required this.message, this.name, this.code});

  final String message;
  final String? name;
  final int? code;

  @override
  String toString() => name == null ? message : '$name: $message';
}

class PublicBackendConfig {
  const PublicBackendConfig({
    required this.contentVersion,
    required this.scoreRulesVersion,
    required this.runDurationSeconds,
    required this.bellDurationSeconds,
  });

  factory PublicBackendConfig.fromJson(Map<String, Object?> json) {
    return PublicBackendConfig(
      contentVersion: json['contentVersion']! as String,
      scoreRulesVersion: json['scoreRulesVersion']! as String,
      runDurationSeconds: json['runDurationSeconds']! as int,
      bellDurationSeconds: json['bellDurationSeconds']! as int,
    );
  }

  final String contentVersion;
  final String scoreRulesVersion;
  final int runDurationSeconds;
  final int bellDurationSeconds;
}

class DailyChallenge {
  const DailyChallenge({
    required this.challengeId,
    required this.date,
    required this.seed,
    required this.contentVersion,
    required this.scoreRulesVersion,
  });

  factory DailyChallenge.fromJson(Map<String, Object?> json) {
    return DailyChallenge(
      challengeId: json['challengeId']! as String,
      date: json['date']! as String,
      seed: json['seed']! as int,
      contentVersion: json['contentVersion']! as String,
      scoreRulesVersion: json['scoreRulesVersion']! as String,
    );
  }

  final String challengeId;
  final String date;
  final int seed;
  final String contentVersion;
  final String scoreRulesVersion;
}

class RankedRunStart {
  const RankedRunStart({required this.runId, required this.startToken});

  factory RankedRunStart.fromJson(Map<String, Object?> json) {
    return RankedRunStart(
      runId: json['runId']! as String,
      startToken: json['startToken']! as String,
    );
  }

  final String runId;
  final String startToken;
}

class JesterStrategyResponse {
  const JesterStrategyResponse({
    required this.plan,
    required this.source,
    required this.planSchemaVersion,
  });

  factory JesterStrategyResponse.fromJson(Map<String, Object?> json) {
    return JesterStrategyResponse(
      plan: Map<String, Object?>.from(json['plan']! as Map),
      source: json['source']! as String,
      planSchemaVersion: json['planSchemaVersion']! as String,
    );
  }

  final Map<String, Object?> plan;
  final String source;
  final String planSchemaVersion;
}

class RemoteLeaderboardEntry {
  const RemoteLeaderboardEntry({
    required this.runId,
    required this.teamName,
    required this.memberNames,
    required this.controlMode,
    required this.score,
    required this.submittedAt,
  });

  factory RemoteLeaderboardEntry.fromJson(Map<String, Object?> json) {
    return RemoteLeaderboardEntry(
      runId: json['runId']! as String,
      teamName: json['teamName']! as String,
      memberNames: (json['memberNames']! as List<Object?>).cast<String>(),
      controlMode: json['controlMode']! as String,
      score: json['score']! as int,
      submittedAt: DateTime.parse(json['submittedAt']! as String),
    );
  }

  final String runId;
  final String teamName;
  final List<String> memberNames;
  final String controlMode;
  final int score;
  final DateTime submittedAt;
}

class BlackkeepBackendService {
  BlackkeepBackendService({this.endpoint, http.Client? client})
    : _client = client ?? createBlackkeepHttpClient();

  factory BlackkeepBackendService.fromEnvironment() {
    const configured = String.fromEnvironment('BLACKKEEP_API_URL');
    return BlackkeepBackendService(
      endpoint: configured.isEmpty ? null : Uri.parse(configured),
    );
  }

  final Uri? endpoint;
  final http.Client _client;
  int _requestId = 0;

  bool get isConfigured => endpoint != null;

  Future<PublicBackendConfig> getPublicConfig() async {
    return PublicBackendConfig.fromJson(
      _map(await _rpc('api.getPublicConfig', const <Object?>[])),
    );
  }

  Future<DailyChallenge> getDailyChallenge([String? date]) async {
    return DailyChallenge.fromJson(
      _map(await _rpc('api.getDailyChallenge', <Object?>[date])),
    );
  }

  Future<void> signUp(String username, String password) async {
    await _rpc('authApi.setAuthState', <Object?>[
      <String, Object>{
        'action': 'signUp',
        'username': username,
        'password': password,
      },
    ]);
  }

  Future<void> signIn(String username, String password) async {
    await _rpc('authApi.setAuthState', <Object?>[
      <String, Object>{
        'action': 'signIn',
        'username': username,
        'password': password,
      },
    ]);
  }

  Future<void> signOut() async {
    await _rpc('authApi.setAuthState', const <Object?>[
      <String, Object>{'action': 'signOut'},
    ]);
  }

  Future<JesterStrategyResponse> requestJesterPlan(
    Map<String, Object> state,
  ) async {
    return JesterStrategyResponse.fromJson(
      _map(await _rpc('api.requestJesterPlan', <Object?>[state])),
    );
  }

  Future<RankedRunStart> startRankedRun({
    required String challengeId,
    required String controlMode,
    required String teamName,
    required List<String> memberNames,
    required List<String> classIds,
  }) async {
    final result = await _rpc('api.startRankedRun', <Object?>[
      <String, Object>{
        'challengeId': challengeId,
        'controlMode': controlMode,
        'teamName': teamName,
        'memberNames': memberNames,
        'classIds': classIds,
      },
    ]);
    return RankedRunStart.fromJson(_map(result));
  }

  Future<int> submitRankedRun({
    required RankedRunStart run,
    required List<Map<String, Object>> events,
    required int finalTick,
  }) async {
    final result = _map(
      await _rpc('api.submitRankedRun', <Object?>[
        <String, Object>{
          'runId': run.runId,
          'startToken': run.startToken,
          'events': events,
          'finalTick': finalTick,
        },
      ]),
    );
    return result['score']! as int;
  }

  Future<List<RemoteLeaderboardEntry>> listLeaderboard({
    required String challengeId,
    required String controlMode,
  }) async {
    final result = await _rpc('api.listLeaderboard', <Object?>[
      challengeId,
      controlMode,
    ]);
    return (result! as List<Object?>)
        .map((entry) => RemoteLeaderboardEntry.fromJson(_map(entry)))
        .toList(growable: false);
  }

  Future<Object?> _rpc(String method, List<Object?> params) async {
    final target = endpoint;
    if (target == null) throw const BackendNotConfiguredException();
    http.Response response;
    try {
      response = await _client
          .post(
            target,
            headers: const <String, String>{'content-type': 'application/json'},
            body: jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': ++_requestId,
              'method': method,
              'params': params,
            }),
          )
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw const BackendTransportException('request timed out');
    } on http.ClientException catch (error) {
      throw BackendTransportException(error.message);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BackendTransportException('HTTP ${response.statusCode}');
    }
    final body = jsonDecode(response.body) as Map<String, Object?>;
    final error = body['error'];
    if (error is Map) {
      final data = error['data'];
      throw BackendRpcException(
        message: error['message']! as String,
        code: error['code'] as int?,
        name: data is Map ? data['name'] as String? : null,
      );
    }
    return body['result'];
  }

  Map<String, Object?> _map(Object? value) {
    return Map<String, Object?>.from(value! as Map);
  }

  void close() => _client.close();
}
