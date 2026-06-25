import 'dart:math';
import 'package:flutter/material.dart';
import 'neon_theme.dart';

class OrientationGuard extends StatefulWidget {
  final Widget child;

  const OrientationGuard({super.key, required this.child});

  @override
  State<OrientationGuard> createState() => _OrientationGuardState();
}

class _OrientationGuardState extends State<OrientationGuard> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    // Animation controller to rotate back and forth between portrait and landscape
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPortrait = constraints.maxHeight > constraints.maxWidth;

        if (isPortrait) {
          return Scaffold(
            backgroundColor: NeonColors.darkBg,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.2,
                  colors: [
                    Color(0xFF140228),
                    NeonColors.darkBg,
                  ],
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated Phone Rotation Indicator
                      AnimatedBuilder(
                        animation: _rotationController,
                        builder: (context, child) {
                          // Map value from 0.0 -> 1.0 to a nice swing rotation
                          // 0 to pi/2 (90 degrees) and back
                          double angle = 0.0;
                          final double val = _rotationController.value;
                          
                          if (val < 0.4) {
                            // Hold portrait
                            angle = 0.0;
                          } else if (val < 0.7) {
                            // Rotate to landscape
                            final t = (val - 0.4) / 0.3;
                            angle = (pi / 2) * Curves.easeInOut.transform(t);
                          } else if (val < 0.9) {
                            // Hold landscape
                            angle = pi / 2;
                          } else {
                            // Rotate back to portrait
                            final t = (val - 0.9) / 0.1;
                            angle = (pi / 2) * (1.0 - Curves.easeInOut.transform(t));
                          }

                          return Transform.rotate(
                            angle: angle,
                            child: child,
                          );
                        },
                        child: Container(
                          width: 80,
                          height: 140,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            border: Border.all(color: NeonColors.cyan, width: 3),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: NeonColors.cyan.withOpacity(0.3),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Screen content glowing lines
                              Positioned(
                                top: 12,
                                child: Container(
                                  width: 50,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: NeonColors.pink.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 22,
                                left: 12,
                                child: Container(
                                  width: 25,
                                  height: 25,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: NeonColors.yellow.withOpacity(0.5)),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              // Grid lines to look futuristic
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _PhoneGridPainter(),
                                ),
                              ),
                              // Home button indicator
                              Positioned(
                                bottom: 6,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: NeonColors.cyan,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 50),
                      
                      // Warn Texts
                      Text(
                        "ROTATE DEVICE",
                        style: NeonTheme.neonStyle(
                          color: NeonColors.pink,
                          fontSize: 24,
                          isBold: true,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        "Please rotate your screen to landscape mode to play Metro Escape.",
                        style: NeonTheme.neonStyle(
                          color: NeonColors.cyan,
                          fontSize: 12,
                          monospace: false,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "SYSTEM STATE: PORTRAIT_LOCK_REQUIRED",
                        style: NeonTheme.neonStyle(
                          color: NeonColors.yellow.withOpacity(0.7),
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // Return normal layout if in landscape
        return widget.child;
      },
    );
  }
}

class _PhoneGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NeonColors.cyan.withOpacity(0.1)
      ..strokeWidth = 1.0;
    
    // Draw 3 horizontal and 2 vertical lines
    for (double y = 40; y < size.height - 20; y += 25) {
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), paint);
    }
    for (double x = 20; x < size.width; x += 20) {
      canvas.drawLine(Offset(x, 15), Offset(x, size.height - 15), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
