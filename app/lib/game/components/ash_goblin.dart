import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../app/blackkeep_theme.dart';
import 'blackkeep_hero.dart';
import 'defense_components.dart';

enum EnemyVisualState { walk, attack }

class AshGoblin extends SpriteAnimationGroupComponent<EnemyVisualState>
    implements DefenseTarget {
  AshGoblin({
    required this.heroes,
    required this.defenses,
    required this.onContact,
    required this.onDefenseContact,
    required this.onDefeated,
    required ui.Image spriteSheet,
    required super.position,
  }) : super(
         animations: _animations(spriteSheet),
         current: EnemyVisualState.walk,
         size: Vector2(48, 56),
         anchor: Anchor.center,
         priority: 15,
         autoResize: false,
       );

  final List<BlackkeepHero> Function() heroes;
  final List<DefenseStructure> Function() defenses;
  final void Function(BlackkeepHero hero) onContact;
  final void Function(DefenseStructure defense) onDefenseContact;
  final VoidCallback onDefeated;
  final Vector2 facing = Vector2(-1, 0);
  int health = 2;
  double contactCooldown = 0;
  double hurtPulse = 0;
  double moveSpeed = 72;
  bool _defeatReported = false;

  final Paint _shadowPaint = Paint()
    ..color = const Color(0x66091611)
    ..isAntiAlias = false;
  final Paint _hurtPaint = Paint()..blendMode = BlendMode.srcATop;

  static Map<EnemyVisualState, SpriteAnimation> _animations(ui.Image image) {
    final frame = Vector2(48, 56);
    return <EnemyVisualState, SpriteAnimation>{
      EnemyVisualState.walk: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.14,
          textureSize: frame,
        ),
      ),
      EnemyVisualState.attack: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.09,
          textureSize: frame,
          texturePosition: Vector2(192, 0),
          loop: false,
        ),
      ),
    };
  }

  @override
  bool get isDefeated => health <= 0;

  @override
  void takeDamage(int amount) {
    if (isDefeated) return;
    health = (health - amount).clamp(0, 2);
    hurtPulse = 0.18;
    if (isDefeated && !_defeatReported) {
      _defeatReported = true;
      onDefeated();
      removeFromParent();
    }
  }

  @override
  void update(double dt) {
    contactCooldown = (contactCooldown - dt).clamp(0, 2);
    hurtPulse = (hurtPulse - dt).clamp(0, 1);
    if (isDefeated) return;

    for (final defense in defenses()) {
      if (defense.isDestroyed) continue;
      final distance = position.distanceToSquared(defense.position);
      if (distance <= 48 * 48) {
        if (contactCooldown <= 0) {
          contactCooldown = 0.9;
          onDefenseContact(defense);
        }
        current = EnemyVisualState.attack;
        super.update(dt);
        return;
      }
    }

    BlackkeepHero? target;
    var closest = double.infinity;
    for (final hero in heroes()) {
      if (hero.isDown) continue;
      final distance = position.distanceToSquared(hero.position);
      if (distance < closest) {
        closest = distance;
        target = hero;
      }
    }
    if (target == null) return;

    final delta = target.position - position;
    if (delta.length2 > 42 * 42) {
      final direction = delta.normalized();
      facing.setFrom(direction);
      position.addScaled(direction, moveSpeed * dt);
      current = EnemyVisualState.walk;
    } else {
      current = EnemyVisualState.attack;
      if (contactCooldown <= 0) {
        contactCooldown = 0.9;
        onContact(target);
      }
    }
    super.update(dt);
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawOval(
      ui.Rect.fromLTWH(6, size.y - 10, size.x - 12, 9),
      _shadowPaint,
    );
    super.render(canvas);
    if (hurtPulse > 0) {
      _hurtPaint.color = BlackkeepColors.fire.withValues(
        alpha: hurtPulse / 0.18 * 0.65,
      );
      canvas.drawRect(size.toRect(), _hurtPaint);
    }
  }
}
