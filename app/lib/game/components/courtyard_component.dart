import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../app/blackkeep_theme.dart';

class CourtyardComponent extends PositionComponent {
  CourtyardComponent({
    required Vector2 arenaSize,
    required this.backgroundSprite,
  }) : super(size: arenaSize, priority: -100);

  final Sprite backgroundSprite;
  double _wardPulse = 0;
  final Paint _wardPaint = Paint()
    ..color = BlackkeepColors.ward.withValues(alpha: 0.22)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  final Paint _motePaint = Paint()..color = BlackkeepColors.candle;

  void resize(Vector2 arenaSize) => size.setFrom(arenaSize);

  @override
  void update(double dt) {
    _wardPulse = (_wardPulse + dt * 0.55) % 1;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    backgroundSprite.render(canvas, size: size);

    final center = Offset(size.x / 2, size.y * 0.61);
    final breath = math.sin(_wardPulse * math.pi * 2) * 5;
    _wardPaint.color = BlackkeepColors.ward.withValues(
      alpha: 0.16 + (_wardPulse < 0.5 ? _wardPulse : 1 - _wardPulse) * 0.18,
    );
    canvas.drawCircle(center, 92 + breath, _wardPaint);
    canvas.drawCircle(center, 55 - breath * 0.35, _wardPaint);

    for (var index = 0; index < 8; index++) {
      final angle = _wardPulse * math.pi * 2 + index * math.pi / 4;
      final radius = 68 + math.sin(angle * 2) * 8;
      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      _motePaint.color = index.isEven
          ? BlackkeepColors.candle.withValues(alpha: 0.72)
          : BlackkeepColors.ward.withValues(alpha: 0.76);
      canvas.drawRect(
        Rect.fromCenter(center: point, width: 3, height: 3),
        _motePaint,
      );
    }
    super.render(canvas);
  }
}
