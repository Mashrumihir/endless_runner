import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';
import 'cyber_robot.dart';

class AudioVisualizer extends Component with HasGameReference<NeonRunnerGame> {
  final int barCount = 14;
  final double barWidth = 18.0;
  final double barGap = 8.0;
  final double depth = 8.0;
  final double depthOffset = 5.0;

  final List<double> _heights = [];
  final List<double> _targetHeights = [];
  final List<double> _speeds = [];
  final Random _random = Random();
  double _time = 0;

  @override
  Future<void> onLoad() async {
    for (int i = 0; i < barCount; i++) {
      _heights.add(0.0);
      _targetHeights.add(0.0);
      _speeds.add(4.0 + _random.nextDouble() * 6.0);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    final isDead = game.player.state == RobotState.dead;
    final isSpeedActive = game.isSpeedBoostActive;

    // Pulse factor based on current speed/active state
    double speedMult = 1.0;
    double maxAmp = 120.0;
    
    if (isDead) {
      // Bouncing flatlines on death
      speedMult = 0.5;
      maxAmp = 10.0;
    } else if (isSpeedActive) {
      // Overdrive visuals during speed boost
      speedMult = 2.2;
      maxAmp = 220.0;
    } else {
      speedMult = (game.currentSpeed / game.baseSpeed);
    }

    for (int i = 0; i < barCount; i++) {
      // Simulate frequency analyzer bands using multi-frequency sine/cosine waves
      double target = 20.0;
      if (!isDead) {
        // High frequency changes combined with low frequency beats
        final mainBeat = sin(_time * _speeds[i] * speedMult + i * 0.8);
        final subBeat = cos(_time * (_speeds[i] * 1.5) * speedMult - i * 1.2);
        final baseHeight = (mainBeat.abs() * 0.7 + subBeat.abs() * 0.3) * maxAmp;
        target = 15.0 + baseHeight;
      } else {
        // Dying down flatline vibration
        target = 8.0 + sin(_time * 15 + i) * 4.0;
      }

      // Smooth interpolation for visualizer bounce fluidness
      final lerpSpeed = isDead ? 5.0 : 15.0;
      _heights[i] += (target - _heights[i]) * lerpSpeed * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    final size = game.canvasSize;
    final groundTop = size.y - NeonRunnerGame.groundHeight;

    // Draw visualizer slightly centered to the left, behind the synthwave sun
    final startX = 50.0;

    for (int i = 0; i < barCount; i++) {
      final x = startX + i * (barWidth + barGap);
      final h = _heights[i];

      // Dynamic color styling for the visualizer gradient based on position
      final baseColor = HSVColor.fromAHSV(
        1.0, 
        ((_time * 15 + i * (360 / barCount)) % 360), 
        0.9, 
        1.0
      ).toColor();

      // Paints
      final frontPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            baseColor.withOpacity(0.15),
            baseColor.withOpacity(0.85),
            Colors.white.withOpacity(0.95),
          ],
          stops: const [0.0, 0.7, 1.0],
        ).createShader(Rect.fromLTWH(x, groundTop - h, barWidth, h));

      final sidePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            baseColor.withOpacity(0.05),
            baseColor.withOpacity(0.55),
            Colors.white.withOpacity(0.65),
          ],
        ).createShader(Rect.fromLTWH(x + barWidth, groundTop - h, depth, h));

      final topPaint = Paint()
        ..color = Color.alphaBlend(Colors.white.withOpacity(0.6), baseColor)
        ..style = PaintingStyle.fill;

      final glowPaint = Paint()
        ..color = baseColor.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
        ..style = PaintingStyle.fill;

      // 1. Neon Glow overlay behind the bar
      canvas.drawRect(
        Rect.fromLTWH(x - 4, groundTop - h - 4, barWidth + 8, h + 8),
        glowPaint,
      );

      // 2. Draw Front Face
      canvas.drawRect(
        Rect.fromLTWH(x, groundTop - h, barWidth, h),
        frontPaint,
      );

      // 3. Draw Side Face (slanted for 3D extrusion)
      final sidePath = Path()
        ..moveTo(x + barWidth, groundTop - h)
        ..lineTo(x + barWidth + depth, groundTop - h - depthOffset)
        ..lineTo(x + barWidth + depth, groundTop - depthOffset)
        ..lineTo(x + barWidth, groundTop)
        ..close();
      canvas.drawPath(sidePath, sidePaint);

      // 4. Draw Top Face (prism ceiling)
      if (h > 5) {
        final topPath = Path()
          ..moveTo(x, groundTop - h)
          ..lineTo(x + depth, groundTop - h - depthOffset)
          ..lineTo(x + barWidth + depth, groundTop - h - depthOffset)
          ..lineTo(x + barWidth, groundTop - h)
          ..close();
        canvas.drawPath(topPath, topPaint);
      }

      // 5. Draw bright neon wireframe borders to enhance 3D grid line feel
      final linePaint = Paint()
        ..color = baseColor.withOpacity(0.7)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;

      canvas.drawRect(Rect.fromLTWH(x, groundTop - h, barWidth, h), linePaint);
      canvas.drawPath(sidePath, linePaint);
    }
  }
}
