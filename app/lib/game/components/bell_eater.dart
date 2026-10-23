import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../app/blackkeep_theme.dart';
import 'blackkeep_hero.dart';
import 'defense_components.dart';

enum BossVisualState { phaseOne, phaseTwo, phaseThree }

class BellEater extends SpriteAnimationGroupComponent<BossVisualState>
    implements DefenseTarget {
  BellEater({
    required this.heroes,
    required this.defenses,
    required this.siegeAnswer,
    required this.onHeroContact,
    required this.onDefenseContact,
    required this.onDefeated,
    required ui.Image spriteSheet,
    required super.position,
  }) : super(
         animations: _animations(spriteSheet),
         current: BossVisualState.phaseOne,
         size: Vector2(128, 128),
         anchor: Anchor.center,
         priority: 30,
         autoResize: false,
       );

  final List<BlackkeepHero> Function() heroes;
  final List<DefenseStructure> Function() defenses;
  final bool siegeAnswer;
  final void Function(BlackkeepHero hero) onHeroContact;
  final void Function(DefenseStructure defense) onDefenseContact;
  final VoidCallback onDefeated;

  int health = 20;
  double attackCooldown = 0;
  double hurtPulse = 0;
  bool _defeatReported = false;

  final Paint _shadowPaint = Paint()
    ..color = const Color(0x88091611)
    ..isAntiAlias = false;
  final Paint _hurtPaint = Paint()..blendMode = BlendMode.srcATop;
  final Paint _phasePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;

  static Map<BossVisualState, SpriteAnimation> _animations(ui.Image image) {
    final data = SpriteAnimationData.sequenced(
      amount: 4,
      stepTime: 0.17,
      textureSize: Vector2(128, 128),
    );
    return <BossVisualState, SpriteAnimation>{
      BossVisualState.phaseOne: SpriteAnimation.fromFrameData(image, data),
      BossVisualState.phaseTwo: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.12,
          textureSize: Vector2(128, 128),
        ),
      ),
      BossVisualState.phaseThree: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.08,
          textureSize: Vector2(128, 128),
        ),
      ),
    };
  }

  int get phase => health > 13
      ? 1
      : health > 6
      ? 2
      : 3;

  @override
  bool get isDefeated => health <= 0;

  @override
  void takeDamage(int amount) {
    if (isDefeated) return;
    health = (health - amount).clamp(0, 20);
    hurtPulse = 0.22;
    if (health == 0 && !_defeatReported) {
      _defeatReported = true;
      onDefeated();
      removeFromParent();
    }
  }

  @override
  void update(double dt) {
    attackCooldown = (attackCooldown - dt).clamp(0, 3);
    hurtPulse = (hurtPulse - dt).clamp(0, 1);
    if (isDefeated) return;
    current = switch (phase) {
      1 => BossVisualState.phaseOne,
      2 => BossVisualState.phaseTwo,
      _ => BossVisualState.phaseThree,
    };

    if (siegeAnswer) {
      final defense = _nearestDefense();
      if (defense != null) {
        _approachOrStrikeDefense(defense, dt);
        super.update(dt);
        return;
      }
    }

    final hero = _nearestHero();
    if (hero != null) _approachOrStrikeHero(hero, dt);
    super.update(dt);
  }

  DefenseStructure? _nearestDefense() {
    DefenseStructure? nearest;
    var closest = double.infinity;
    for (final defense in defenses()) {
      if (defense.isDestroyed) continue;
      final distance = position.distanceToSquared(defense.position);
      if (distance < closest) {
        closest = distance;
        nearest = defense;
      }
    }
    return nearest;
  }

  BlackkeepHero? _nearestHero() {
    BlackkeepHero? nearest;
    var closest = double.infinity;
    for (final hero in heroes()) {
      if (hero.isDown) continue;
      final distance = position.distanceToSquared(hero.position);
      if (distance < closest) {
        closest = distance;
        nearest = hero;
      }
    }
    return nearest;
  }

  void _approachOrStrikeDefense(DefenseStructure defense, double dt) {
    final delta = defense.position - position;
    if (delta.length2 > 74 * 74) {
      position.addScaled(delta.normalized(), (32 + phase * 5) * dt);
    } else if (attackCooldown <= 0) {
      attackCooldown = 1.15 - phase * 0.12;
      onDefenseContact(defense);
    }
  }

  void _approachOrStrikeHero(BlackkeepHero hero, double dt) {
    final delta = hero.position - position;
    if (delta.length2 > 72 * 72) {
      position.addScaled(delta.normalized(), (35 + phase * 6) * dt);
    } else if (attackCooldown <= 0) {
      attackCooldown = 1.15 - phase * 0.12;
      onHeroContact(hero);
    }
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawOval(
      ui.Rect.fromLTWH(10, size.y - 20, size.x - 20, 17),
      _shadowPaint,
    );
    super.render(canvas);
    if (phase >= 2) {
      _phasePaint.color =
          (phase == 2 ? BlackkeepColors.fire : BlackkeepColors.candle)
              .withValues(alpha: phase == 2 ? 0.48 : 0.72);
      canvas.drawCircle(
        ui.Offset(size.x / 2, size.y / 2),
        phase == 2 ? 34 : 43,
        _phasePaint,
      );
    }
    if (hurtPulse > 0) {
      _hurtPaint.color = BlackkeepColors.fire.withValues(
        alpha: hurtPulse / 0.22 * 0.62,
      );
      canvas.drawRect(size.toRect(), _hurtPaint);
    }
  }
}
