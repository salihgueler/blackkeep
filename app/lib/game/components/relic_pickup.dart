import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/blackkeep_theme.dart';

enum RelicEffect {
  trueNames,
  cinders,
  sharedFate,
  hourglass,
  silence,
  gravedigger,
  mirror,
  shortcut,
}

class RelicDefinition {
  const RelicDefinition({
    required this.id,
    required this.name,
    required this.effect,
    required this.lore,
  });

  factory RelicDefinition.fromJson(Map<String, Object?> json) {
    return RelicDefinition(
      id: json['id']! as String,
      name: json['name']! as String,
      effect: RelicEffect.values.byName(json['effect']! as String),
      lore: json['lore']! as String,
    );
  }

  static Future<List<RelicDefinition>> loadAll() async {
    final encoded = await rootBundle.loadString('assets/data/relics.json');
    final json = jsonDecode(encoded) as Map<String, Object?>;
    if (json['version'] != '1.0.0') {
      throw StateError('Unsupported relic rules version');
    }
    final relics = (json['relics']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(RelicDefinition.fromJson)
        .toList(growable: false);
    if (relics.length != 8 ||
        relics.map((relic) => relic.id).toSet().length != 8) {
      throw StateError('Blackkeep requires eight unique relic definitions');
    }
    return relics;
  }

  final String id;
  final String name;
  final RelicEffect effect;
  final String lore;
}

class RelicPickup extends PositionComponent {
  RelicPickup({
    required this.definition,
    required this.onCollected,
    required this.sprite,
    required super.position,
  }) : super(size: Vector2.all(48), anchor: Anchor.center, priority: 12);

  final RelicDefinition definition;
  final void Function(RelicDefinition definition) onCollected;
  final Sprite sprite;
  bool collected = false;
  double pulse = 0;

  void collect() {
    if (collected) return;
    collected = true;
    onCollected(definition);
    removeFromParent();
  }

  @override
  void update(double dt) {
    pulse = (pulse + dt) % 1.0;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final breath = math.sin(pulse * math.pi * 2);
    canvas.drawCircle(
      Offset(size.x / 2, size.y / 2),
      24 + breath * 3,
      Paint()
        ..color = BlackkeepColors.candle.withValues(
          alpha: 0.13 + (breath + 1) * 0.05,
        ),
    );
    sprite.render(canvas, size: size);
    super.render(canvas);
  }
}
