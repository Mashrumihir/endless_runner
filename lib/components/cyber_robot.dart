import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/neon_runner_game.dart';
import 'neon_obstacle.dart';
import 'particle_effect.dart';
import '../services/audio_service.dart';

enum RobotState { running, jumping, sliding, dead }

class CyberRobot extends PositionComponent with CollisionCallbacks, HasGameRef<NeonRunnerGame> {
  static const double playerWidth = 55;
  static const double playerHeight = 85;
  static const double slidingHeight = 45;

  RobotState state = RobotState.running;
  
  // Physics
  double velocityY = 0;
  final double gravity = 1500;
  final double jumpForce = -580;
  double groundY = 0;

  // Timers
  double slideTimer = 0;
  final double slideDuration = 0.65;
  double runTime = 0;
  
  // Invulnerability
  double invulnerableTimer = 0;
  bool get isInvulnerable => invulnerableTimer > 0;

  // Components & Visuals
  late RectangleHitbox hitbox;
  late NeonParticleSystem particleSystem;
  
  // Custom paints
  final Paint neonCyan = Paint()
    ..color = const Color(0xFF00F0FF)
    ..strokeWidth = 3
    ..style = PaintingStyle.stroke;

  final Paint neonCyanFill = Paint()
    ..color = const Color(0xFF00F0FF)
    ..style = PaintingStyle.fill;

  final Paint neonPink = Paint()
    ..color = const Color(0xFFFF007F)
    ..strokeWidth = 3
    ..style = PaintingStyle.stroke;

  final Paint neonPinkFill = Paint()
    ..color = const Color(0xFFFF007F)
    ..style = PaintingStyle.fill;

  final Paint bodyPaint = Paint()
    ..color = const Color(0xFF0D0221)
    ..style = PaintingStyle.fill;

  final Paint glowOverlay = Paint()
    ..color = const Color(0x3300F0FF)
    ..style = PaintingStyle.fill
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

  CyberRobot() : super(size: Vector2(playerWidth, playerHeight));

  @override
  Future<void> onLoad() async {
    // Positioning
    position = Vector2(100, 100);
    
    // Add collision hitbox
    hitbox = RectangleHitbox(
      size: Vector2(playerWidth - 10, playerHeight),
      position: Vector2(5, 0),
    );
    add(hitbox);
    
    // Particle system reference will be fetched from game on loading or added locally
    particleSystem = gameRef.particleSystem;
  }

  void jump() {
    if (state == RobotState.running) {
      velocityY = jumpForce;
      state = RobotState.jumping;
      AudioService().playSfx('jump');
      
      // Spawn exhaust dust
      particleSystem.spawnSparks(
        Vector2(position.x + size.x / 2, groundY),
        const Color(0xFF00F0FF),
        count: 8,
      );
    }
  }

  void slide() {
    if (state == RobotState.running || state == RobotState.jumping) {
      state = RobotState.sliding;
      slideTimer = slideDuration;
      AudioService().playSfx('slide');
      
      // Update hitbox for sliding height
      hitbox.size = Vector2(playerWidth - 10, slidingHeight);
      hitbox.position = Vector2(5, playerHeight - slidingHeight);
      
      // Spawn sparks if on ground
      if (state != RobotState.jumping) {
        particleSystem.spawnSparks(
          Vector2(position.x + size.x / 2, groundY),
          const Color(0xFFFF007F),
          count: 5,
        );
      }
    }
  }

  void stopSliding() {
    if (state == RobotState.sliding) {
      state = RobotState.running;
      hitbox.size = Vector2(playerWidth - 10, playerHeight);
      hitbox.position = Vector2(5, 0);
    }
  }

  void triggerInvulnerability(double duration) {
    invulnerableTimer = duration;
  }

  void hit() {
    if (gameRef.isSpeedBoostActive) {
      // Speed boost makes the player invincible and smashes obstacles
      return;
    }
    
    if (gameRef.isShieldActive) {
      // Consume shield
      gameRef.deactivateShield();
      triggerInvulnerability(1.5);
      AudioService().playSfx('shield_hit');
      particleSystem.spawnSparks(
        position + size / 2,
        const Color(0xFFFFE600),
        count: 20,
        speedMultiplier: 2.0,
      );
      
      // Screenslap on Shield Hit
      gameRef.triggerShake(duration: 0.35, intensity: 6.0);
      gameRef.triggerFlash(duration: 0.2, color: const Color(0xFFFFEA00));
      return;
    }

    if (isInvulnerable) return;

    // Game Over
    state = RobotState.dead;
    AudioService().playSfx('crash');
    particleSystem.spawnSparks(
      position + size / 2,
      const Color(0xFFFF007F),
      count: 35,
      speedMultiplier: 2.5,
    );
    
    // Screenslap on Death
    gameRef.triggerShake(duration: 0.65, intensity: 14.0);
    gameRef.triggerFlash(duration: 0.35, color: const Color(0xFFFF007F));
    
    gameRef.gameOver();
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (state == RobotState.dead) return;

    // Update timers
    if (isInvulnerable) {
      invulnerableTimer -= dt;
    }

    if (state == RobotState.sliding) {
      slideTimer -= dt;
      if (slideTimer <= 0) {
        stopSliding();
      } else {
        // Emit slide particles
        // Emit slide particles
        if (position.y + size.y >= groundY) {
          particleSystem.spawnTrail(
            Vector2(position.x + 10, groundY - 5),
            const Color(0xFFFF007F),
          );
        }
      }
    }

    // Detect if landing/running on top of a train
    double currentGroundY = groundY;
    for (final component in gameRef.children) {
      if (component is NeonObstacle && component.type == ObstacleType.cyberTrain) {
        final playerBottom = position.y + playerHeight;
        final playerRight = position.x + playerWidth;
        final playerLeft = position.x;
        
        final trainTop = component.position.y;
        final trainLeft = component.position.x;
        final trainRight = component.position.x + component.size.x;
        
        if (playerRight > trainLeft + 5 && playerLeft < trainRight - 5) {
          if (playerBottom <= trainTop + 15 && velocityY >= 0) {
            currentGroundY = trainTop;
            break;
          }
        }
      }
    }

    // Apply vertical physics
    velocityY += gravity * dt;
    position.y += velocityY * dt;

    // Check ground/platform collision
    if (position.y + playerHeight >= currentGroundY) {
      position.y = currentGroundY - playerHeight;
      velocityY = 0;
      
      if (state == RobotState.jumping) {
        state = RobotState.running;
        // Impact particles
        particleSystem.spawnSparks(
          Vector2(position.x + size.x / 2, currentGroundY),
          const Color(0xFF00F0FF),
          count: 5,
        );
      }
    }

    // Increment running time for leg kinematics
    if (state == RobotState.running || (state == RobotState.sliding && position.y + playerHeight >= groundY)) {
      // Speed up animation if speed boost is active
      double animSpeed = gameRef.isSpeedBoostActive ? 22 : 12;
      runTime += dt * animSpeed;
      
      // Emit running sparks from heels
      if (runTime % 0.5 < dt) {
        particleSystem.spawnTrail(
          Vector2(position.x + 15, groundY - 2),
          const Color(0xFF00F0FF),
        );
      }
    }

    // Jetpack exhaust if jumping
    if (state == RobotState.jumping && velocityY < 0) {
      particleSystem.spawnTrail(
        Vector2(position.x + 10, position.y + size.y - 15),
        const Color(0xFFFF007F),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    // Flash if invulnerable
    if (isInvulnerable && (runTime * 15).toInt() % 2 == 0) {
      return;
    }

    super.render(canvas);

    // Speed boost trails
    if (gameRef.isSpeedBoostActive) {
      final trailPaint = Paint()
        ..color = const Color(0x66FFEA00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      
      // Draw ghost trail silhouette offset behind player
      canvas.save();
      canvas.translate(-25, 0);
      _drawRobotBody(canvas, trailPaint, trailPaint, trailPaint);
      canvas.restore();
    }

    // Setup base glowing values
    final Paint activeCyan = neonCyan;
    final Paint activePink = neonPink;
    final Paint activeCyanFill = neonCyanFill;

    _drawRobotBody(canvas, activeCyan, activePink, activeCyanFill);

    // Draw active Shield bubble around player
    if (gameRef.isShieldActive) {
      final shieldPaint = Paint()
        ..color = const Color(0xFFFFFF00)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final shieldGlow = Paint()
        ..color = const Color(0x33FFFF00)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      double radius = max(size.x, size.y) * 0.7;
      Vector2 center = size / 2;
      
      canvas.drawCircle(center.toOffset(), radius, shieldGlow);
      canvas.drawCircle(center.toOffset(), radius, shieldPaint);
      
      // Rotating ring segment
      final path = Path()
        ..addArc(
          Rect.fromCircle(center: center.toOffset(), radius: radius),
          runTime,
          pi * 0.5,
        )
        ..addArc(
          Rect.fromCircle(center: center.toOffset(), radius: radius),
          runTime + pi,
          pi * 0.5,
        );
      canvas.drawPath(path, Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke);
    }
  }

  void _drawRobotBody(Canvas canvas, Paint cyanSt, Paint pinkSt, Paint cyanFl) {
    if (state == RobotState.sliding) {
      _drawSlidingRobot(canvas, cyanSt, pinkSt, cyanFl);
    } else {
      _drawRunningRobot(canvas, cyanSt, pinkSt, cyanFl);
    }
  }

  void _drawRunningRobot(Canvas canvas, Paint cyanSt, Paint pinkSt, Paint cyanFl) {
    // 1. Torso/Chest (Center of coordinate: x: 15 to 40, y: 25 to 55)
    final chestRect = Rect.fromLTWH(18, 25, 20, 30);
    final rChest = RRect.fromRectAndRadius(chestRect, const Radius.circular(5));
    canvas.drawRRect(rChest, bodyPaint);
    canvas.drawRRect(rChest, cyanSt);
    
    // Core (power center)
    final coreCenter = Offset(28, 40);
    canvas.drawCircle(coreCenter, 5, glowOverlay);
    canvas.drawCircle(coreCenter, 3.5, cyanFl);

    // 2. Head (x: 18 to 38, y: 5 to 22)
    final headCenter = Offset(28, 14);
    canvas.drawCircle(headCenter, 9, bodyPaint);
    canvas.drawCircle(headCenter, 9, cyanSt);
    
    // Cyber Visor (glowing pink)
    final visorPath = Path()
      ..moveTo(25, 11)
      ..lineTo(37, 13)
      ..lineTo(35, 18)
      ..lineTo(25, 18)
      ..close();
    canvas.drawPath(visorPath, neonPinkFill);
    canvas.drawPath(visorPath, pinkSt);

    // Antenna
    canvas.drawLine(const Offset(28, 5), const Offset(32, 0), cyanSt);
    canvas.drawCircle(const Offset(32, 0), 2, cyanFl);

    // 3. Legs (Trigonometric running animation)
    // Leg 1 (Foreground leg)
    _drawLeg(canvas, const Offset(23, 52), runTime, cyanSt, cyanFl, true);
    
    // Leg 2 (Background leg)
    _drawLeg(canvas, const Offset(33, 52), runTime + pi, pinkSt, neonPinkFill, false);

    // 4. Arms (Swing opposite to legs)
    // Back Arm
    _drawArm(canvas, const Offset(32, 28), runTime + pi, pinkSt, false);
    // Front Arm
    _drawArm(canvas, const Offset(22, 28), runTime, cyanSt, true);
  }

  void _drawSlidingRobot(Canvas canvas, Paint cyanSt, Paint pinkSt, Paint cyanFl) {
    // Tilted chest
    final chestRect = Rect.fromLTWH(10, 48, 28, 18);
    final rChest = RRect.fromRectAndRadius(chestRect, const Radius.circular(4));
    canvas.drawRRect(rChest, bodyPaint);
    canvas.drawRRect(rChest, cyanSt);

    // Glowing core
    final coreCenter = Offset(28, 57);
    canvas.drawCircle(coreCenter, 4, glowOverlay);
    canvas.drawCircle(coreCenter, 2.5, cyanFl);

    // Head tilted forward (x: 35 to 50)
    final headCenter = Offset(43, 44);
    canvas.drawCircle(headCenter, 8, bodyPaint);
    canvas.drawCircle(headCenter, 8, cyanSt);
    
    // Cyber Visor (facing right-down)
    final visorPath = Path()
      ..moveTo(42, 42)
      ..lineTo(50, 45)
      ..lineTo(47, 49)
      ..lineTo(41, 48)
      ..close();
    canvas.drawPath(visorPath, neonPinkFill);
    canvas.drawPath(visorPath, pinkSt);

    // Sliding Legs (stretched backward)
    // Left Leg
    final legPath1 = Path()
      ..moveTo(12, 57)
      ..lineTo(2, 65)
      ..lineTo(-8, 65);
    canvas.drawPath(legPath1, cyanSt);
    canvas.drawCircle(const Offset(-8, 65), 3, cyanFl);

    // Right Leg
    final legPath2 = Path()
      ..moveTo(18, 57)
      ..lineTo(5, 69)
      ..lineTo(-3, 69);
    canvas.drawPath(legPath2, pinkSt);
    canvas.drawCircle(const Offset(-3, 69), 3, neonPinkFill);

    // Arms (pointing forward for aerodynamic slide)
    canvas.drawLine(const Offset(25, 52), const Offset(42, 55), cyanSt);
    canvas.drawCircle(const Offset(42, 55), 2.5, cyanFl);
  }

  void _drawLeg(Canvas canvas, Offset hip, double phase, Paint outline, Paint jointFill, bool isFront) {
    // Run cycle: Hip -> Knee -> Foot
    // Angle oscillates
    final hipAngle = sin(phase) * 0.6 + 0.2; // Hip swing range
    final kneeAngle = cos(phase) * 0.7 + 0.6; // Knee flexing range

    // Knee position
    const legUpperLength = 16.0;
    final kneeX = hip.dx + legUpperLength * sin(hipAngle);
    final kneeY = hip.dy + legUpperLength * cos(hipAngle);
    final knee = Offset(kneeX, kneeY);

    // Ankle/Foot position
    const legLowerLength = 16.0;
    final ankleX = kneeX + legLowerLength * sin(hipAngle - kneeAngle);
    final ankleY = kneeY + legLowerLength * cos(hipAngle - kneeAngle);
    final foot = Offset(ankleX, ankleY);

    // Draw upper leg
    canvas.drawLine(hip, knee, outline);
    // Draw lower leg
    canvas.drawLine(knee, foot, outline);
    
    // Draw joints
    canvas.drawCircle(hip, 2.5, jointFill);
    canvas.drawCircle(knee, 2, jointFill);
    
    // Draw foot pad (neon line)
    canvas.drawLine(foot + const Offset(-4, 0), foot + const Offset(4, 0), outline);
  }

  void _drawArm(Canvas canvas, Offset shoulder, double phase, Paint outline, bool isFront) {
    final armAngle = -sin(phase) * 0.5 + 0.1; // swings opposite to legs
    
    const armLength = 14.0;
    final elbowX = shoulder.dx + armLength * sin(armAngle);
    final elbowY = shoulder.dy + armLength * cos(armAngle);
    final elbow = Offset(elbowX, elbowY);

    const handLength = 12.0;
    final handX = elbowX + handLength * sin(armAngle + 0.4);
    final handY = elbowY + handLength * cos(armAngle + 0.4);
    final hand = Offset(handX, handY);

    canvas.drawLine(shoulder, elbow, outline);
    canvas.drawLine(elbow, hand, outline);
    
    canvas.drawCircle(shoulder, 2, outline);
    canvas.drawCircle(elbow, 1.5, outline);
    canvas.drawCircle(hand, 2, outline);
  }
}
