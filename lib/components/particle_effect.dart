import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class NeonParticle {
  Vector2 position;
  Vector2 velocity;
  double lifeTime;
  double maxLife;
  Color color;
  double size;

  NeonParticle({
    required this.position,
    required this.velocity,
    required this.maxLife,
    required this.color,
    required this.size,
  }) : lifeTime = maxLife;

  bool update(double dt) {
    position += velocity * dt;
    // Add a bit of gravity or air resistance
    velocity.y += 20 * dt;
    lifeTime -= dt;
    return lifeTime > 0;
  }
}

class NeonParticleSystem extends PositionComponent {
  final List<NeonParticle> _particles = [];
  final Random _random = Random();

  void spawnSparks(Vector2 pos, Color color, {int count = 5, double speedMultiplier = 1.0}) {
    for (int i = 0; i < count; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = (10 + _random.nextDouble() * 80) * speedMultiplier;
      _particles.add(
        NeonParticle(
          position: pos.clone(),
          velocity: Vector2(cos(angle) * speed, sin(angle) * speed - 20),
          maxLife: 0.3 + _random.nextDouble() * 0.4,
          color: color,
          size: 2.0 + _random.nextDouble() * 4.0,
        ),
      );
    }
  }

  void spawnTrail(Vector2 pos, Color color) {
    // Jetpack or slide trail
    _particles.add(
      NeonParticle(
        position: pos.clone(),
        velocity: Vector2(-150 - _random.nextDouble() * 50, _random.nextDouble() * 30 - 15),
        maxLife: 0.2 + _random.nextDouble() * 0.2,
        color: color.withOpacity(0.8),
        size: 3.0 + _random.nextDouble() * 3.0,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _particles.removeWhere((p) => !p.update(dt));
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    for (final p in _particles) {
      final opacity = (p.lifeTime / p.maxLife).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = p.color.withOpacity(opacity)
        ..style = PaintingStyle.fill;
        
      // Neon glow effect (simple double-circle render for performance)
      final glowPaint = Paint()
        ..color = p.color.withOpacity(opacity * 0.3)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      canvas.drawCircle(p.position.toOffset(), p.size * 2, glowPaint);
      canvas.drawCircle(p.position.toOffset(), p.size, paint);
    }
  }
}
