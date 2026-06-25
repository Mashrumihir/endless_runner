import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';
import 'cyber_robot.dart';

enum ObstacleType { cyberTrain, lowHurdle, highBarrier }

class NeonObstacle extends PositionComponent with CollisionCallbacks, HasGameRef<NeonRunnerGame> {
  final ObstacleType type;
  final Random _random = Random();
  double _time = 0;
  
  // Custom paints
  final Paint neonPink = Paint()
    ..color = const Color(0xFFFF007F)
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;

  final Paint neonPinkFill = Paint()
    ..color = const Color(0xFFFF007F)
    ..style = PaintingStyle.fill;

  final Paint neonOrange = Paint()
    ..color = const Color(0xFFFF5E00)
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;

  final Paint neonOrangeFill = Paint()
    ..color = const Color(0xFFFF5E00)
    ..style = PaintingStyle.fill;

  final Paint laserGlow = Paint()
    ..color = const Color(0x33FF0055)
    ..strokeWidth = 8
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  final Paint laserCore = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..strokeWidth = 2.5;

  late RectangleHitbox hitbox;
  double initialY = 0;

  NeonObstacle({
    required this.type,
    required Vector2 position,
    required Vector2 size,
  }) : super(position: position, size: size);

  @override
  Future<void> onLoad() async {
    initialY = position.y;

    // Define collision hitboxes based on type
    switch (type) {
      case ObstacleType.cyberTrain:
        hitbox = RectangleHitbox(
          size: Vector2(size.x - 14, size.y - 12),
          position: Vector2(7, 12), // small margin at top for landing detection
        );
        break;
      case ObstacleType.lowHurdle:
        hitbox = RectangleHitbox(
          size: Vector2(size.x - 10, size.y - 6),
          position: Vector2(5, 6),
        );
        break;
      case ObstacleType.highBarrier:
        hitbox = RectangleHitbox(
          size: Vector2(size.x - 10, size.y - 35),
          position: Vector2(5, 0), // solid at upper portion
        );
        break;
    }
    add(hitbox);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    // Move left based on game speed
    position.x -= gameRef.currentSpeed * dt;

    // Remove if off-screen
    if (position.x + size.x < -50) {
      removeFromParent();
    }

    // Cyber Train exhaust particles
    if (type == ObstacleType.cyberTrain && _random.nextDouble() > 0.45) {
      gameRef.particleSystem.spawnTrail(
        Vector2(position.x + size.x - 5, position.y + size.y - 20),
        const Color(0xFFFF007F),
      );
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is CyberRobot) {
      if (type == ObstacleType.cyberTrain) {
        final playerBottom = other.position.y + CyberRobot.playerHeight;
        final trainTop = position.y;
        
        // If landing on top of the train, ignore collision damage
        if (playerBottom <= trainTop + 15) {
          return;
        }
      }
      
      other.hit();
      // If speed boost is active, destroy this obstacle on impact
      if (gameRef.isSpeedBoostActive) {
        gameRef.particleSystem.spawnSparks(
          position + size / 2,
          const Color(0xFFFF007F),
          count: 20,
          speedMultiplier: 1.5,
        );
        removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    switch (type) {
      case ObstacleType.cyberTrain:
        _drawCyberTrain(canvas);
        break;
      case ObstacleType.lowHurdle:
        _drawLowHurdle(canvas);
        break;
      case ObstacleType.highBarrier:
        _drawHighBarrier(canvas);
        break;
    }
  }

  void _drawCyberTrain(Canvas canvas) {
    // 3D perspective bullet train car (faces left, moves left)
    final double hue = (_time * 45) % 360;
    final Color neonColor = HSVColor.fromAHSV(1.0, hue, 0.95, 1.0).toColor();

    final bodyPath = Path()
      ..moveTo(size.x, size.y)
      ..lineTo(25, size.y)
      ..quadraticBezierTo(2, size.y, 0, 48) // bullet nose curve
      ..lineTo(0, 20)
      ..quadraticBezierTo(2, 0, 25, 0)
      ..lineTo(size.x, 0)
      ..close();

    // Render underglow
    final glowPaint = Paint()
      ..color = neonColor.withOpacity(0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawRect(Rect.fromLTWH(20, size.y - 8, size.x - 40, 16), glowPaint);

    // Train solid background
    final bgPaint = Paint()..color = const Color(0xFF070014)..style = PaintingStyle.fill;
    canvas.drawPath(bodyPath, bgPaint);

    // Neon outline border
    final borderPaint = Paint()
      ..color = neonColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(bodyPath, borderPaint);

    // Draw bullet cockpit windshield (on the left side)
    final cockpitPath = Path()
      ..moveTo(2, 22)
      ..lineTo(28, 12)
      ..lineTo(24, 38)
      ..lineTo(2, 38)
      ..close();
    canvas.drawPath(cockpitPath, Paint()..color = const Color(0xFF00F0FF).withOpacity(0.85));
    canvas.drawPath(cockpitPath, Paint()
      ..color = const Color(0xFF00F0FF)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke);

    // Side windows (rectangular horizontal neon slits)
    final windowColor = neonColor.withOpacity(0.4);
    final winBorder = Paint()
      ..color = neonColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 4; i++) {
      final double wx = 55.0 + i * 45.0;
      final wrect = Rect.fromLTWH(wx, 15, 30, 15);
      canvas.drawRect(wrect, Paint()..color = windowColor);
      canvas.drawRect(wrect, winBorder);
    }

    // Side decals (sleek horizontal lines)
    final linePaint = Paint()
      ..color = neonColor.withOpacity(0.35)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(55, size.y - 25), Offset(size.x - 15, size.y - 25), linePaint);
    canvas.drawLine(Offset(50, size.y - 20), Offset(size.x - 20, size.y - 20), linePaint);

    // Glowing headlights (shining left toward the runner)
    final headlightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [
          const Color(0x99FFEA00),
          const Color(0x00FFEA00),
        ],
      ).createShader(Rect.fromLTWH(-90, size.y - 38, 90, 30));

    final headlightPath = Path()
      ..moveTo(2, size.y - 32)
      ..lineTo(-90, size.y - 48)
      ..lineTo(-90, size.y - 2)
      ..lineTo(2, size.y - 18)
      ..close();
    canvas.drawPath(headlightPath, headlightPaint);

    // Headlight bulb
    canvas.drawCircle(Offset(2, size.y - 25), 4, Paint()..color = const Color(0xFFFFEA00));

    // Spinning wheels underneath
    _draw3DWheel(canvas, Offset(45, size.y - 3), neonColor);
    _draw3DWheel(canvas, Offset(size.x - 45, size.y - 3), neonColor);
  }

  void _drawLowHurdle(Canvas canvas) {
    final double hue = (_time * 120) % 360;
    final Color neonColor = HSVColor.fromAHSV(1.0, hue, 0.9, 1.0).toColor();

    // safety barricade legs
    final legPaint = Paint()
      ..color = const Color(0xFF130026)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = neonColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Left A-frame leg
    final pathLeft = Path()
      ..moveTo(0, size.y)
      ..lineTo(10, size.y - 30)
      ..lineTo(14, size.y - 30)
      ..lineTo(24, size.y)
      ..lineTo(17, size.y)
      ..lineTo(12, size.y - 15)
      ..lineTo(7, size.y)
      ..close();
    canvas.drawPath(pathLeft, legPaint);
    canvas.drawPath(pathLeft, borderPaint);

    // Right A-frame leg
    final pathRight = Path()
      ..moveTo(size.x - 24, size.y)
      ..lineTo(size.x - 14, size.y - 30)
      ..lineTo(size.x - 10, size.y - 30)
      ..lineTo(size.x, size.y)
      ..lineTo(size.x - 7, size.y)
      ..lineTo(size.x - 12, size.y - 15)
      ..lineTo(size.x - 17, size.y)
      ..close();
    canvas.drawPath(pathRight, legPaint);
    canvas.drawPath(pathRight, borderPaint);

    // Horizontal warning board
    final boardRect = Rect.fromLTWH(0, 5, size.x, 15);
    canvas.drawRect(boardRect, Paint()..color = const Color(0xFF0F001D));
    canvas.drawRect(boardRect, borderPaint);

    // Hazard stripes (diagonal lines)
    final stripePaint = Paint()
      ..color = neonColor.withOpacity(0.85)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;
    
    for (double i = 8; i < size.x; i += 16) {
      canvas.drawLine(Offset(i, 5), Offset(i - 8, 20), stripePaint);
    }
  }

  void _drawHighBarrier(Canvas canvas) {
    final double hue = (_time * 100) % 360;
    final Color neonColor = HSVColor.fromAHSV(1.0, hue, 0.95, 1.0).toColor();

    final borderPaint = Paint()
      ..color = neonColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw side support pillars rising to the top
    canvas.drawRect(Rect.fromLTWH(2, 0, 6, size.y), Paint()..color = const Color(0xFF0D001C));
    canvas.drawRect(Rect.fromLTWH(2, 0, 6, size.y), borderPaint);
    canvas.drawRect(Rect.fromLTWH(size.x - 8, 0, 6, size.y), Paint()..color = const Color(0xFF0D001C));
    canvas.drawRect(Rect.fromLTWH(size.x - 8, 0, 6, size.y), borderPaint);

    // Overhead warning sign
    final signRect = Rect.fromLTWH(0, 0, size.x, 42);
    canvas.drawRect(signRect, Paint()..color = const Color(0xFF070014));
    canvas.drawRect(signRect, Paint()
      ..color = neonColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke);

    // Glowing underglow for the sign
    final signGlow = Paint()
      ..color = neonColor.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawRect(Rect.fromLTWH(0, 42, size.x, 6), signGlow);

    // Draw hazard chevron arrows on the sign
    final arrowPaint = Paint()
      ..color = neonColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final yCenter = 21.0;
    for (double x = 12; x < size.x; x += 18) {
      canvas.drawLine(Offset(x, yCenter - 8), Offset(x + 5, yCenter), arrowPaint);
      canvas.drawLine(Offset(x + 5, yCenter), Offset(x, yCenter + 8), arrowPaint);
    }
  }

  void _draw3DWheel(Canvas canvas, Offset center, Color neonColor) {
    final wheelWidth = 24.0;
    final wheelHeight = 16.0;
    
    // Wheel rubber tire
    final tirePaint = Paint()
      ..color = const Color(0xFF05000B)
      ..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: center, width: wheelWidth, height: wheelHeight), tirePaint);
    
    // Wheel neon rim
    final rimPaint = Paint()
      ..color = neonColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawOval(Rect.fromCenter(center: center, width: wheelWidth, height: wheelHeight), rimPaint);

    // Rotating spokes (angled in 3D)
    final spokeCount = 4;
    final rotationAngle = -_time * 10.0;
    
    for (int i = 0; i < spokeCount; i++) {
      final angle = rotationAngle + (i * pi / spokeCount);
      final rx = (wheelWidth / 2) * cos(angle);
      final ry = (wheelHeight / 2) * sin(angle);
      
      canvas.drawLine(
        center,
        Offset(center.dx + rx, center.dy + ry),
        Paint()
          ..color = neonColor.withOpacity(0.8)
          ..strokeWidth = 1.2,
      );
    }
    
    // Inner axle cap
    canvas.drawCircle(center, 2.5, Paint()..color = Colors.white);
  }
}
