import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';

class CyberpunkSky extends Component with HasGameRef<NeonRunnerGame> {
  final Random _random = Random();
  final List<Offset> _stars = [];

  @override
  Future<void> onLoad() async {
    // Generate star coordinates
    final size = gameRef.canvasSize;
    for (int i = 0; i < 60; i++) {
      _stars.add(Offset(_random.nextDouble() * size.x, _random.nextDouble() * (size.y * 0.6)));
    }
  }

  @override
  void render(Canvas canvas) {
    final size = gameRef.canvasSize;

    // Draw deep purple sky background gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF07000E),
          const Color(0xFF130129),
          const Color(0xFF280242),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), bgPaint);

    // Draw stars
    final starPaint = Paint()..color = const Color(0xAAFFFFFF);
    for (final star in _stars) {
      canvas.drawCircle(star, 1.0 + _random.nextDouble() * 0.8, starPaint);
    }

    // Draw Synthwave Grid Sun
    _drawSynthwaveSun(canvas, size);
  }

  void _drawSynthwaveSun(Canvas canvas, Vector2 screenSize) {
    final sunCenter = Offset(screenSize.x * 0.75, screenSize.y * 0.35);
    final sunRadius = screenSize.y * 0.22;
    
    // Sun glowing background
    final glowPaint = Paint()
      ..color = const Color(0x44FF007F)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 35);
    canvas.drawCircle(sunCenter, sunRadius * 1.3, glowPaint);

    // Draw sun base gradient (Yellow to Pink)
    final sunPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFFEA00),
          const Color(0xFFFF007F),
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius));

    // Draw Sun with horizontal grid cuts
    canvas.save();
    
    // Create the clipping path for synthwave sun lines
    final clipPath = Path();
    clipPath.addOval(Rect.fromCircle(center: sunCenter, radius: sunRadius));
    
    // Intersect clip path to exclude horizontal slices
    // Slices get thicker as they go down the sun
    final cutPath = Path()..addRect(Rect.fromLTWH(0, 0, screenSize.x, screenSize.y));
    
    double endY = sunCenter.dy + sunRadius;
    double currentY = sunCenter.dy - sunRadius * 0.2;
    
    double cutHeight = 3.0;
    double gap = 12.0;

    while (currentY < endY) {
      // Remove horizontal slice
      cutPath.addRect(Rect.fromLTWH(sunCenter.dx - sunRadius * 1.2, currentY, sunRadius * 2.4, cutHeight));
      // Increase cut size and gap dynamically as we go lower
      cutHeight += 1.4;
      gap += 0.8;
      currentY += cutHeight + gap;
    }

    // Set paths
    final sunClipPath = Path.combine(PathOperation.difference, clipPath, cutPath);
    canvas.clipPath(sunClipPath);
    canvas.drawCircle(sunCenter, sunRadius, sunPaint);
    canvas.restore();
  }
}

class CitySkyline extends PositionComponent with HasGameRef<NeonRunnerGame> {
  final List<_Building> _buildings = [];
  final Random _random = Random();
  double _scrollOffset = 0;

  @override
  Future<void> onLoad() async {
    final size = gameRef.canvasSize;
    // Generate initial buildings to cover screen width + buffer
    double currentX = 0;
    while (currentX < size.x + 300) {
      final width = 60.0 + _random.nextDouble() * 70.0;
      final height = 100.0 + _random.nextDouble() * 150.0;
      _buildings.add(_Building(
        x: currentX,
        width: width,
        height: height,
        color: _random.nextBool() ? const Color(0xFF18032C) : const Color(0xFF0F011C),
        windowColor: _random.nextBool() 
            ? const Color(0x3300F0FF) 
            : const Color(0x33FF007F),
      ));
      currentX += width - 5.0; // overlap slightly
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Parallax scrolling speed (15% of game speed)
    final scrollSpeed = gameRef.currentSpeed * 0.15;
    _scrollOffset += scrollSpeed * dt;

    // Shift buildings left, recycle those that go offscreen
    for (int i = 0; i < _buildings.length; i++) {
      final b = _buildings[i];
      if (b.x + b.width - _scrollOffset < -50) {
        // Find maximum X in current list to place behind it
        double maxX = 0;
        for (final other in _buildings) {
          if (other.x > maxX) maxX = other.x;
        }
        b.x = maxX + b.width - 5;
        b.height = 100.0 + _random.nextDouble() * 150.0;
        b.windowColor = _random.nextBool() 
            ? const Color(0x3300F0FF) 
            : const Color(0x33FF007F);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final size = gameRef.canvasSize;
    final groundY = size.y - NeonRunnerGame.groundHeight;

    for (final b in _buildings) {
      final rect = Rect.fromLTWH(
        b.x - _scrollOffset,
        groundY - b.height,
        b.width,
        b.height,
      );

      final buildingPaint = Paint()
        ..color = b.color
        ..style = PaintingStyle.fill;

      final outlinePaint = Paint()
        ..color = const Color(0xFF1D083A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawRect(rect, buildingPaint);
      canvas.drawRect(rect, outlinePaint);

      // Draw neon window grid inside the building
      _drawWindows(canvas, rect, b.windowColor);
    }
  }

  void _drawWindows(Canvas canvas, Rect buildingRect, Color winColor) {
    final winPaint = Paint()..color = winColor;
    final winWidth = 4.0;
    final winHeight = 6.0;
    final gapX = 8.0;
    final gapY = 12.0;

    double startX = buildingRect.left + 8.0;
    double endX = buildingRect.right - 8.0;
    double startY = buildingRect.top + 15.0;
    double endY = buildingRect.bottom - 10.0;

    for (double x = startX; x < endX; x += winWidth + gapX) {
      for (double y = startY; y < endY; y += winHeight + gapY) {
        // Draw windows with some random variations
        if ((x + y).toInt() % 3 != 0) {
          canvas.drawRect(Rect.fromLTWH(x, y, winWidth, winHeight), winPaint);
        }
      }
    }
  }
}

class _Building {
  double x;
  double width;
  double height;
  final Color color;
  Color windowColor;

  _Building({
    required this.x,
    required this.width,
    required this.height,
    required this.color,
    required this.windowColor,
  });
}

class GroundGrid extends PositionComponent with HasGameRef<NeonRunnerGame> {
  double _scrollOffset = 0;
  final double gridSpacing = 40.0;

  @override
  void update(double dt) {
    super.update(dt);
    // Ground scrolls at full game speed
    _scrollOffset += gameRef.currentSpeed * dt;
    if (_scrollOffset >= gridSpacing) {
      _scrollOffset %= gridSpacing;
    }
  }

  @override
  void render(Canvas canvas) {
    final size = gameRef.canvasSize;
    final groundTop = size.y - NeonRunnerGame.groundHeight;
    final groundHeight = NeonRunnerGame.groundHeight;

    // 1. Draw solid dark background for ground
    final groundBGPaint = Paint()..color = const Color(0xFF07000F);
    canvas.drawRect(Rect.fromLTWH(0, groundTop, size.x, groundHeight), groundBGPaint);

    // 2. Draw glowing horizon line separating city/ground
    final horizonPaint = Paint()
      ..color = const Color(0xFFFF007F)
      ..strokeWidth = 3;
    final horizonGlow = Paint()
      ..color = const Color(0xAAFF007F)
      ..strokeWidth = 8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      
    canvas.drawLine(Offset(0, groundTop), Offset(size.x, groundTop), horizonGlow);
    canvas.drawLine(Offset(0, groundTop), Offset(size.x, groundTop), horizonPaint);

    // 3. Draw horizontal moving grid lines
    final linePaint = Paint()
      ..color = const Color(0xFF00F0FF).withOpacity(0.4)
      ..strokeWidth = 1.5;

    for (double x = -_scrollOffset; x < size.x; x += gridSpacing) {
      canvas.drawLine(
        Offset(x, groundTop),
        Offset(x - 80, groundTop + groundHeight), // Perspective slant
        linePaint,
      );
    }

    // 4. Draw horizontal parallel lines getting wider as they come forward
    double currentY = groundTop;
    double step = 8.0;
    while (currentY < size.y) {
      canvas.drawLine(
        Offset(0, currentY),
        Offset(size.x, currentY),
        linePaint,
      );
      step += 4.5; // wider spacing for depth perspective
      currentY += step;
    }
  }
}
