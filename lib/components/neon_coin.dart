import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';
import 'cyber_robot.dart';
import '../services/audio_service.dart';

class NeonCoin extends PositionComponent with CollisionCallbacks, HasGameRef<NeonRunnerGame> {
  double _time = 0;
  final double spinSpeed = 6.0;
  final double floatAmplitude = 8.0;
  double startY = 0;

  // Custom paints
  final Paint neonGold = Paint()
    ..color = const Color(0xFFFFEA00)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  final Paint neonGoldFill = Paint()
    ..color = const Color(0xFFFFEA00)
    ..style = PaintingStyle.fill;

  final Paint coinGlow = Paint()
    ..color = const Color(0x44FFEA00)
    ..style = PaintingStyle.fill
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  NeonCoin({required Vector2 position}) : super(position: position, size: Vector2(25, 25));

  @override
  Future<void> onLoad() async {
    startY = position.y;
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    // Magnet powerup logic
    if (gameRef.isMagnetActive && gameRef.player.state != RobotState.dead) {
      final playerCenter = gameRef.player.position + gameRef.player.size / 2;
      final coinCenter = position + size / 2;
      final toPlayer = playerCenter - coinCenter;
      final distance = toPlayer.length;

      // Magnet pull range: 250 pixels
      if (distance < 250) {
        final pullSpeed = 500.0 * (1.0 - (distance / 250)); // pulls stronger when closer
        toPlayer.normalize();
        
        // Combine magnet velocity with normal screen scroll
        position += toPlayer * (pullSpeed + 150) * dt;
        // Dampen normal scrolling to fly toward player
        position.x -= gameRef.currentSpeed * 0.3 * dt;
      } else {
        // Standard movement
        position.x -= gameRef.currentSpeed * dt;
        position.y = startY + sin(_time * 4) * floatAmplitude;
      }
    } else {
      // Standard movement
      position.x -= gameRef.currentSpeed * dt;
      position.y = startY + sin(_time * 4) * floatAmplitude;
    }

    // Remove if off-screen
    if (position.x + size.x < -50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is CyberRobot) {
      // Collect coin
      gameRef.collectCoin();
      AudioService().playSfx('coin');
      
      // Spawn golden particle sparks
      gameRef.particleSystem.spawnSparks(
        position + size / 2,
        const Color(0xFFFFEA00),
        count: 6,
      );
      
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final center = size / 2;
    // Simulate 3D spinning by scaling X width with cosine wave
    final scaleX = cos(_time * spinSpeed).abs();

    canvas.save();
    canvas.translate(center.x, center.y);
    canvas.scale(scaleX, 1.0);

    // Glowing base
    canvas.drawCircle(Offset.zero, size.x / 2, coinGlow);
    // Dark metallic backing
    canvas.drawCircle(Offset.zero, size.x / 2, Paint()..color = const Color(0xFF0F001D));
    // Gold borders
    canvas.drawCircle(Offset.zero, size.x / 2, neonGold);
    canvas.drawCircle(Offset.zero, size.x / 3, neonGold);

    // Draw inner 'C' cyber symbol
    final path = Path()
      ..addArc(
        Rect.fromCircle(center: Offset.zero, radius: size.x / 4.5),
        pi * 0.25,
        pi * 1.5,
      );
    canvas.drawPath(path, neonGold);

    canvas.restore();
  }
}
