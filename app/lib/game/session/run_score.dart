import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

class ValorRankRule {
  const ValorRankRule({
    required this.id,
    required this.label,
    required this.threshold,
    required this.multiplier,
  });

  factory ValorRankRule.fromJson(Map<String, Object?> json) {
    return ValorRankRule(
      id: json['id']! as String,
      label: json['label']! as String,
      threshold: json['threshold']! as int,
      multiplier: (json['multiplier']! as num).toDouble(),
    );
  }

  final String id;
  final String label;
  final int threshold;
  final double multiplier;
}

class ScoreEventRule {
  const ScoreEventRule({
    required this.category,
    required this.baseValue,
    required this.valorEligible,
    required this.preservation,
  });

  factory ScoreEventRule.fromJson(Map<String, Object?> json) {
    return ScoreEventRule(
      category: json['category']! as String,
      baseValue: json['baseValue']! as int,
      valorEligible: json['valorEligible']! as bool,
      preservation: json['preservation'] as bool? ?? false,
    );
  }

  final String category;
  final int baseValue;
  final bool valorEligible;
  final bool preservation;
}

class RunScoreRules {
  const RunScoreRules({
    required this.version,
    required this.valorRanks,
    required this.events,
  });

  static Future<RunScoreRules> load() async {
    final encoded = await rootBundle.loadString('assets/data/score_rules.json');
    final json = jsonDecode(encoded) as Map<String, Object?>;
    final ranks = (json['valorRanks']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(ValorRankRule.fromJson)
        .toList(growable: false);
    final rawEvents = json['events']! as Map<String, Object?>;
    final events = rawEvents.map(
      (key, value) => MapEntry(
        key,
        ScoreEventRule.fromJson(value! as Map<String, Object?>),
      ),
    );
    return RunScoreRules(
      version: json['version']! as String,
      valorRanks: ranks,
      events: events,
    );
  }

  final String version;
  final List<ValorRankRule> valorRanks;
  final Map<String, ScoreEventRule> events;

  ScoreEventRule ruleFor(String type) {
    final rule = events[type];
    if (rule == null) throw StateError('Unknown score event: $type');
    return rule;
  }

  ValorRankRule rankForChain(int chain) {
    return valorRanks.lastWhere((rank) => chain >= rank.threshold);
  }
}

class RunScoreEvent {
  const RunScoreEvent({
    required this.eventId,
    required this.tick,
    required this.type,
    required this.category,
    required this.actor,
    required this.targetId,
    required this.baseValue,
    required this.valorMultiplier,
    required this.rulesVersion,
  });

  final String eventId;
  final int tick;
  final String type;
  final String category;
  final String actor;
  final String targetId;
  final int baseValue;
  final double valorMultiplier;
  final String rulesVersion;

  Map<String, Object> toJson() => <String, Object>{
    'eventId': eventId,
    'tick': tick,
    'type': type,
    'category': category,
    'actor': actor,
    'targetId': targetId,
    'baseValue': baseValue,
    'valorMultiplier': valorMultiplier,
    'rulesVersion': rulesVersion,
  };
}

class RunScoreLedger {
  RunScoreLedger(this.rules) : _currentRank = rules.rankForChain(0);

  final RunScoreRules rules;
  final List<RunScoreEvent> _events = <RunScoreEvent>[];
  final Set<String> _eventIds = <String>{};
  late ValorRankRule _currentRank;
  String? _lastValorCategory;
  int _valorChain = 0;
  int _currentTick = 0;
  double _weightedValorTicks = 0;
  int _actionSubtotal = 0;
  int _preservationBonus = 0;
  int _penalties = 0;

  List<RunScoreEvent> get events => List<RunScoreEvent>.unmodifiable(_events);
  ValorRankRule get valorRank => _currentRank;
  int get actionSubtotal => _actionSubtotal;
  int get preservationBonus => _preservationBonus;
  int get penalties => _penalties;

  double get averageValorMultiplier {
    if (_currentTick == 0) return _currentRank.multiplier;
    return _weightedValorTicks / _currentTick;
  }

  int get score => math.max(
    0,
    (_actionSubtotal * averageValorMultiplier).round() +
        _preservationBonus +
        _penalties,
  );

  void advanceToTick(int tick) {
    if (tick < _currentTick) throw StateError('Score ticks must be monotonic');
    _weightedValorTicks += (tick - _currentTick) * _currentRank.multiplier;
    _currentTick = tick;
  }

  bool record({
    required String eventId,
    required int tick,
    required String type,
    required String actor,
    required String targetId,
  }) {
    if (_eventIds.contains(eventId)) return false;
    advanceToTick(tick);
    final rule = rules.ruleFor(type);
    if (rule.valorEligible && rule.category != _lastValorCategory) {
      _valorChain = math.min(_valorChain + 1, 8);
      _lastValorCategory = rule.category;
      _currentRank = rules.rankForChain(_valorChain);
    }
    final event = RunScoreEvent(
      eventId: eventId,
      tick: tick,
      type: type,
      category: rule.category,
      actor: actor,
      targetId: targetId,
      baseValue: rule.baseValue,
      valorMultiplier: _currentRank.multiplier,
      rulesVersion: rules.version,
    );
    _eventIds.add(eventId);
    _events.add(event);
    if (rule.baseValue < 0) {
      _penalties += rule.baseValue;
    } else if (rule.preservation) {
      _preservationBonus += rule.baseValue;
    } else {
      _actionSubtotal += rule.baseValue;
    }
    if (type == 'heroDown') {
      _valorChain = 0;
      _lastValorCategory = null;
      _currentRank = rules.rankForChain(0);
    }
    return true;
  }
}
