import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';
import 'cyber_robot.dart';
import '../services/audio_service.dart';

enum PowerupType { magnet, shield, speedBoost }

class NeonPowerup extends PositionComponent with CollisionCallbacks, HasGameRef<NeonRunnerGame> {
  final PowerupType type;
  double _time = 0;
  final double floatAmplitude = 10.0;
  double startY = 0;

  // Custom paints
  final Paint neonCyan = Paint()
    ..color = const Color(0xFF00F0FF)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  final Paint neonMagenta = Paint()
    ..color = const Color(0xFFFF007F)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  final Paint neonYellow = Paint()
    ..color = const Color(0xFFFFEA00)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  NeonPowerup({
    required this.type,
    required Vector2 position,
  }) : super(position: position, size: Vector2(30, 30));

  @override
  Future<void> onLoad() async {
    startY = position.y;
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    // Move left
    position.x -= gameRef.currentSpeed * dt;
    // Floating motion
    position.y = startY + sin(_time * 3.5) * floatAmplitude;

    // Remove if off-screen
    if (position.x + size.x < -50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is CyberRobot) {
      Color sparkColor;
      
      // Activate powerup on game reference
      switch (type) {
        case PowerupType.shield:
          gameRef.activateShield();
          AudioService().playSfx('powerup_shield');
          sparkColor = const Color(0xFF00F0FF);
          gameRef.triggerShake(duration: 0.25, intensity: 4.5);
          gameRef.triggerFlash(duration: 0.15, color: const Color(0xFF00F0FF));
          break;
        case PowerupType.magnet:
          gameRef.activateMagnet();
          AudioService().playSfx('powerup_magnet');
          sparkColor = const Color(0xFFFFEA00);
          gameRef.triggerShake(duration: 0.25, intensity: 4.5);
          gameRef.triggerFlash(duration: 0.15, color: const Color(0xFFFFEA00));
          break;
        case PowerupType.speedBoost:
          gameRef.activateSpeedBoost();
          AudioService().playSfx('powerup_boost');
          sparkColor = const Color(0xFFFF007F);
          break;
      }

      // Spawn bright particle sparks
      gameRef.particleSystem.spawnSparks(
        position + size / 2,
        sparkColor,
        count: 15,
        speedMultiplier: 1.5,
      );

      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final center = size / 2;
    final radius = size.x / 2;
    
    // Draw neon container ring
    Paint ringPaint;
    Color glowColor;
    
    switch (type) {
      case PowerupType.shield:
        ringPaint = neonCyan;
        glowColor = const Color(0x3300F0FF);
        break;
      case PowerupType.magnet:
        ringPaint = neonYellow;
        glowColor = const Color(0x33FFEA00);
        break;
      case PowerupType.speedBoost:
        ringPaint = neonMagenta;
        glowColor = const Color(0x33FF007F);
        break;
    }

    final bgGlow = Paint()
      ..color = glowColor
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Render container
    canvas.drawCircle(center.toOffset(), radius, bgGlow);
    canvas.drawCircle(center.toOffset(), radius, Paint()..color = const Color(0xFF0C001C));
    canvas.drawCircle(center.toOffset(), radius, ringPaint);
    
    // Draw rotating glowing details around it
    final dashPaint = Paint()
      ..color = ringPaint.color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center.toOffset(), radius: radius + 4),
      _time * 2,
      pi * 0.4,
      false,
      dashPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center.toOffset(), radius: radius + 4),
      _time * 2 + pi,
      pi * 0.4,
      false,
      dashPaint,
    );

    // Draw symbol inside
    canvas.save();
    canvas.translate(center.x, center.y);
    
    switch (type) {
      case PowerupType.shield:
        _drawShieldIcon(canvas);
        break;
      case PowerupType.magnet:
        _drawMagnetIcon(canvas);
        break;
      case PowerupType.speedBoost:
        _drawBoostIcon(canvas);
        break;
    }
    canvas.restore();
  }

  void _drawShieldIcon(Canvas canvas) {
    final path = Path()
      ..moveTo(0, -9)
      ..quadraticBezierTo(7, -9, 8, -5)
      ..lineTo(8, 2)
      ..quadraticBezierTo(8, 8, 0, 11)
      ..quadraticBezierTo(-8, 8, -8, 2)
      ..lineTo(-8, -5)
      ..quadraticBezierTo(-7, -9, 0, -9)
      ..close();
    
    canvas.drawPath(path, Paint()..color = const Color(0x6600F0FF));
    canvas.drawPath(path, neonCyan);
  }

  void _drawMagnetIcon(Canvas canvas) {
    // Horseshoe magnet
    final path = Path()
      // outer loop
      ..moveTo(-6, -7)
      ..lineTo(-6, 2)
      ..arcToPoint(
        const Offset(6, 2),
        radius: const Radius.circular(6),
        clockwise: false,
      )
      ..lineTo(6, -7)
      // right tip
      ..lineTo(3, -7)
      // inner loop
      ..lineTo(3, 2)
      ..arcToPoint(
        const Offset(-3, 2),
        radius: const Radius.circular(3),
        clockwise: true,
      )
      ..lineTo(-3, -7)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0x66FFEA00));
    canvas.drawPath(path, neonYellow);
    
    // North/South pole indicator tips
    final northPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    canvas.drawRect(const Rect.fromLTWH(-6, -9, 3, 2), northPaint);
    canvas.drawRect(const Rect.fromLTWH(3, -9, 3, 2), northPaint);
  }

  void _drawBoostIcon(Canvas canvas) {
    // Lightning bolt
    final path = Path()
      ..moveTo(2, -10)
      ..lineTo(-7, 1)
      ..lineTo(-1, 1)
      ..lineTo(-3, 10)
      ..lineTo(6, -1)
      ..lineTo(0, -1)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0x66FF007F));
    canvas.drawPath(path, neonMagenta);
  }
}
