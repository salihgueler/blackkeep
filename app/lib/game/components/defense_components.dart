import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../app/blackkeep_theme.dart';

enum DefenseKind {
  barricade('BARRICADE'),
  ballista('BALLISTA'),
  wardPylon('WARD PYLON');

  const DefenseKind(this.label);
  final String label;
}

abstract interface class DefenseTarget {
  Vector2 get position;
  bool get isDefeated;
  void takeDamage(int amount);
}

class DefenseSocket extends PositionComponent {
  DefenseSocket({required this.socketId, required super.position})
    : super(size: Vector2.all(62), anchor: Anchor.center, priority: 2);

  final String socketId;
  bool occupied = false;
  double _pulse = 0;
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  @override
  void update(double dt) {
    _pulse = (_pulse + dt) % 1;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    _ringPaint.color = occupied
        ? BlackkeepColors.iron.withValues(alpha: 0.20)
        : BlackkeepColors.brass.withValues(alpha: 0.42 + _pulse * 0.18);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 27, _ringPaint);
    if (!occupied) {
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        20,
        _ringPaint..color = BlackkeepColors.ward.withValues(alpha: 0.20),
      );
    }
    super.render(canvas);
  }
}

abstract class DefenseStructure extends PositionComponent {
  DefenseStructure({
    required this.kind,
    required this.socket,
    required this.maxHealth,
    required this.onDestroyed,
    required this.sprite,
    super.priority = 10,
  }) : health = maxHealth,
       super(
         position: socket.position.clone(),
         size: Vector2.all(80),
         anchor: Anchor.center,
       ) {
    socket.occupied = true;
  }

  final DefenseKind kind;
  final DefenseSocket socket;
  final int maxHealth;
  final void Function(DefenseStructure structure) onDestroyed;
  final Sprite sprite;
  int health;
  double hurtPulse = 0;
  bool _destroyed = false;

  bool get isDestroyed => _destroyed;

  void takeDamage(int amount) {
    if (_destroyed) return;
    health = (health - amount).clamp(0, maxHealth);
    hurtPulse = 0.2;
    if (health == 0) {
      _destroyed = true;
      socket.occupied = false;
      onDestroyed(this);
      removeFromParent();
    }
  }

  @override
  void update(double dt) {
    hurtPulse = (hurtPulse - dt).clamp(0, 1);
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    sprite.render(canvas, size: size);
    final pipPaint = Paint()..color = BlackkeepColors.candle;
    for (var index = 0; index < health; index++) {
      canvas.drawRect(Rect.fromLTWH(17 + index * 10, 70, 7, 3), pipPaint);
    }
    if (hurtPulse > 0) {
      canvas.drawRect(
        size.toRect(),
        Paint()
          ..color = BlackkeepColors.fire.withValues(
            alpha: hurtPulse / 0.2 * 0.55,
          )
          ..blendMode = BlendMode.srcATop,
      );
    }
    super.render(canvas);
  }
}

class Barricade extends DefenseStructure {
  Barricade({
    required super.socket,
    required super.onDestroyed,
    required super.sprite,
  }) : super(kind: DefenseKind.barricade, maxHealth: 5);
}

class Ballista extends DefenseStructure {
  Ballista({
    required super.socket,
    required super.onDestroyed,
    required super.sprite,
    required this.targets,
  }) : super(kind: DefenseKind.ballista, maxHealth: 4, priority: 12);

  final Iterable<DefenseTarget> Function() targets;
  double _cooldown = 0;
  double _recoil = 0;

  @override
  void update(double dt) {
    _cooldown = (_cooldown - dt).clamp(0, 2);
    _recoil = (_recoil - dt).clamp(0, 0.16);
    if (!isDestroyed && _cooldown <= 0) {
      final target = _nearestTarget(235);
      if (target != null) {
        target.takeDamage(2);
        _cooldown = 1.15;
        _recoil = 0.16;
      }
    }
    super.update(dt);
  }

  DefenseTarget? _nearestTarget(double range) {
    DefenseTarget? nearest;
    var closest = range * range;
    for (final target in targets()) {
      if (target.isDefeated) continue;
      final distance = position.distanceToSquared(target.position);
      if (distance < closest) {
        closest = distance;
        nearest = target;
      }
    }
    return nearest;
  }

  @override
  void render(Canvas canvas) {
    if (_recoil > 0) {
      canvas.save();
      canvas.translate(-3, 0);
      super.render(canvas);
      canvas.restore();
      return;
    }
    super.render(canvas);
  }
}

class WardPylon extends DefenseStructure {
  WardPylon({
    required super.socket,
    required super.onDestroyed,
    required super.sprite,
    required this.targets,
  }) : super(kind: DefenseKind.wardPylon, maxHealth: 3, priority: 13);

  final Iterable<DefenseTarget> Function() targets;
  double _cooldown = 0;
  double _pulse = 0;

  @override
  void update(double dt) {
    _cooldown = (_cooldown - dt).clamp(0, 3);
    _pulse = (_pulse + dt) % 1;
    if (!isDestroyed && _cooldown <= 0) {
      var struck = false;
      for (final target in targets()) {
        if (target.isDefeated ||
            position.distanceToSquared(target.position) > 132 * 132) {
          continue;
        }
        target.takeDamage(1);
        struck = true;
      }
      if (struck) _cooldown = 1.8;
    }
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final glow = 0.10 + _pulse * 0.12;
    canvas.drawCircle(
      Offset(size.x / 2, size.y / 2),
      35 + _pulse * 5,
      Paint()..color = BlackkeepColors.ward.withValues(alpha: glow),
    );
    super.render(canvas);
  }
}
