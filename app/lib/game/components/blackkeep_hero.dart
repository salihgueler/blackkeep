import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../app/blackkeep_theme.dart';
import '../../app/team_identity.dart';

enum HeroControl { humanOne, humanTwo, jester }

enum HeroVisualState { idle, walk, attack, down }

class BlackkeepHero extends SpriteAnimationGroupComponent<HeroVisualState> {
  BlackkeepHero({
    required this.memberName,
    required this.heroClass,
    required this.control,
    required this.arenaSize,
    required ui.Image spriteSheet,
    this.followTarget,
    required super.position,
  }) : super(
         animations: _animations(spriteSheet),
         current: HeroVisualState.idle,
         size: Vector2(64, 80),
         anchor: Anchor.center,
         priority: 20,
         autoResize: false,
       );

  final String memberName;
  final HeroClass heroClass;
  final HeroControl control;
  final Vector2 Function() arenaSize;
  final Vector2 Function()? followTarget;
  final Vector2 movement = Vector2.zero();
  final Vector2 facing = Vector2(0, -1);
  int health = 5;
  double attackCooldown = 0;
  double attackPulse = 0;
  double hurtPulse = 0;

  final Paint _shadowPaint = Paint()
    ..color = const Color(0x72091611)
    ..isAntiAlias = false;
  final Paint _pulsePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;
  final Paint _hurtPaint = Paint()..blendMode = BlendMode.srcATop;

  static const double speed = 176;

  static Map<HeroVisualState, SpriteAnimation> _animations(ui.Image image) {
    final frame = Vector2(64, 80);
    return <HeroVisualState, SpriteAnimation>{
      HeroVisualState.idle: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 2,
          stepTime: 0.34,
          textureSize: frame,
        ),
      ),
      HeroVisualState.walk: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.13,
          textureSize: frame,
        ),
      ),
      HeroVisualState.attack: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 4,
          stepTime: 0.07,
          textureSize: frame,
          texturePosition: Vector2(256, 0),
          loop: false,
        ),
      ),
      HeroVisualState.down: SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: 1,
          stepTime: 1,
          textureSize: frame,
          loop: false,
        ),
      ),
    };
  }

  bool get isDown => health <= 0;

  void setMovement(double x, double y) {
    movement.setValues(x, y);
    if (movement.length2 > 1) movement.normalize();
    if (movement.length2 > 0.02) facing.setFrom(movement.normalized());
  }

  bool beginAttack() {
    if (isDown || attackCooldown > 0) return false;
    attackCooldown = heroClass == HeroClass.warden ? 0.42 : 0.34;
    attackPulse = 0.28;
    return true;
  }

  void takeDamage(int amount) {
    if (isDown || hurtPulse > 0) return;
    health = (health - amount).clamp(0, 5);
    hurtPulse = 0.35;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(
      TextComponent(
        text: memberName.toUpperCase(),
        anchor: Anchor.bottomCenter,
        position: Vector2(size.x / 2, 1),
        priority: 40,
        textRenderer: TextPaint(
          style: TextStyle(
            color: control == HeroControl.humanOne
                ? BlackkeepColors.ward
                : BlackkeepColors.candle,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            shadows: const <Shadow>[
              Shadow(color: Colors.black, offset: Offset(0, 2), blurRadius: 4),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void update(double dt) {
    attackCooldown = (attackCooldown - dt).clamp(0, 2);
    attackPulse = (attackPulse - dt).clamp(0, 1);
    hurtPulse = (hurtPulse - dt).clamp(0, 1);
    if (isDown) movement.setZero();
    if (control == HeroControl.jester && !isDown) _updateJesterIntent();

    position.addScaled(movement, speed * dt);
    final bounds = arenaSize();
    final minX = size.x / 2 + 18;
    final maxX = bounds.x - size.x / 2 - 18;
    final minY = size.y / 2 + 92;
    final maxY = bounds.y - size.y / 2 - 26;
    if (minX <= maxX) position.x = position.x.clamp(minX, maxX);
    if (minY <= maxY) position.y = position.y.clamp(minY, maxY);

    current = isDown
        ? HeroVisualState.down
        : attackPulse > 0
        ? HeroVisualState.attack
        : movement.length2 > 0.02
        ? HeroVisualState.walk
        : HeroVisualState.idle;
    super.update(dt);
  }

  void _updateJesterIntent() {
    final targetProvider = followTarget;
    if (targetProvider == null) {
      movement.setZero();
      return;
    }
    final delta = targetProvider() - position;
    if (delta.length2 > 145 * 145) {
      movement.setFrom(delta.normalized());
      facing.setFrom(movement);
    } else if (delta.length2 < 74 * 74) {
      movement.setZero();
    } else {
      movement
        ..setValues(-delta.y, delta.x)
        ..normalize()
        ..scale(0.28);
      facing.setFrom(delta.normalized());
    }
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawOval(
      ui.Rect.fromLTWH(10, size.y - 14, size.x - 20, 12),
      _shadowPaint,
    );
    super.render(canvas);
    if (isDown) {
      canvas.save();
      canvas.translate(size.x / 2, size.y / 2);
      canvas.rotate(-0.8);
      canvas.translate(-size.x / 2, -size.y / 2);
      canvas.restore();
      canvas.drawRect(size.toRect(), Paint()..color = const Color(0x770E1513));
    }
    if (hurtPulse > 0) {
      _hurtPaint.color = BlackkeepColors.fire.withValues(
        alpha: hurtPulse / 0.35 * 0.55,
      );
      canvas.drawRect(size.toRect(), _hurtPaint);
    }
    if (attackPulse > 0) {
      final accent = control == HeroControl.humanOne
          ? BlackkeepColors.ward
          : BlackkeepColors.candle;
      _pulsePaint.color = accent.withValues(alpha: attackPulse / 0.28);
      final center = ui.Offset(
        size.x / 2 + facing.x * 39,
        size.y / 2 + facing.y * 39,
      );
      canvas.drawArc(
        ui.Rect.fromCircle(
          center: center,
          radius: heroClass == HeroClass.warden ? 29 : 23,
        ),
        -1.8,
        3.2,
        false,
        _pulsePaint,
      );
    }
  }
}
