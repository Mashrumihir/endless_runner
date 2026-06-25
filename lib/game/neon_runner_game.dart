import 'dart:math';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/background_grid.dart';
import '../components/cyber_robot.dart';
import '../components/neon_coin.dart';
import '../components/neon_obstacle.dart';
import '../components/neon_powerup.dart';
import '../components/particle_effect.dart';
import '../components/audio_visualizer.dart';
import '../models/score_record.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

class NeonRunnerGame extends FlameGame with HasCollisionDetection, TapCallbacks, KeyboardEvents {
  static const double groundHeight = 100.0;
  
  late CyberRobot player;
  late NeonParticleSystem particleSystem;
  
  // Game states
  double currentSpeed = 350.0;
  final double baseSpeed = 350.0;
  final double maxSpeed = 750.0;
  
  double distance = 0;
  int coinsCollected = 0;
  int score = 0;
  
  // Powerups timers
  double shieldTimer = 0;
  double magnetTimer = 0;
  double speedBoostTimer = 0;
  
  bool get isShieldActive => shieldTimer > 0;
  bool get isMagnetActive => magnetTimer > 0;
  bool get isSpeedBoostActive => speedBoostTimer > 0;

  // Spawning system
  double _spawnTimer = 0;
  double _nextSpawnInterval = 2.0;
  final Random _random = Random();

  // Screenslap (Screen Shake & Flash) variables
  double _shakeTimer = 0;
  double _shakeIntensity = 0;
  double _flashTimer = 0;
  double _maxFlashDuration = 0.2;
  Color _flashColor = Colors.red;

  // Callbacks for Overlay UI
  VoidCallback? onGameOverCallback;
  VoidCallback? onScoreUpdateCallback;

  @override
  Color backgroundColor() => const Color(0xFF07000E);

  @override
  Future<void> onLoad() async {
    // 1. Add background components
    add(CyberpunkSky());
    add(AudioVisualizer());
    add(CitySkyline());
    add(GroundGrid());

    // 2. Add particle system
    particleSystem = NeonParticleSystem();
    add(particleSystem);

    // 3. Add player
    player = CyberRobot();
    player.groundY = canvasSize.y - groundHeight;
    player.position = Vector2(100, player.groundY - CyberRobot.playerHeight);
    add(player);
    
    // Start spawn timer
    _spawnTimer = 1.0; // spawn first element quickly
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      player.groundY = size.y - groundHeight;
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (player.state == RobotState.dead || paused) return;

    final touchX = event.localPosition.x;
    final screenWidth = canvasSize.x;
    
    // Tap right side to Jump, left side to Slide
    if (touchX > screenWidth / 2) {
      player.jump();
    } else {
      player.slide();
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (player.state == RobotState.dead || paused) {
      return KeyEventResult.ignored;
    }

    final isKeyDown = event is KeyDownEvent;
    
    if (isKeyDown) {
      // Space or Arrow Up to Jump
      if (keysPressed.contains(LogicalKeyboardKey.space) || 
          keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
        player.jump();
        return KeyEventResult.handled;
      }
      
      // Arrow Down to Slide
      if (keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
        player.slide();
        return KeyEventResult.handled;
      }
    }
    
    return KeyEventResult.ignored;
  }

  @override
  void update(double dt) {
    // Tick down screenslap effects
    if (_shakeTimer > 0) {
      _shakeTimer -= dt;
      if (_shakeTimer <= 0) _shakeIntensity = 0;
    }
    if (_flashTimer > 0) {
      _flashTimer -= dt;
    }

    if (player.state == RobotState.dead) {
      super.update(dt);
      return;
    }

    super.update(dt);

    // 1. Update powerup timers
    if (shieldTimer > 0) shieldTimer -= dt;
    if (magnetTimer > 0) magnetTimer -= dt;
    
    if (speedBoostTimer > 0) {
      speedBoostTimer -= dt;
      if (speedBoostTimer <= 0) {
        // Return to normal speed
        currentSpeed = baseSpeed + (distance * 0.1).clamp(0, maxSpeed - baseSpeed);
      }
    } else {
      // Gradually increase game speed based on distance
      currentSpeed = (baseSpeed + distance * 0.1).clamp(baseSpeed, maxSpeed);
    }

    // 2. Update distance run & total score
    distance += currentSpeed * dt * 0.05; // 0.05 factor to feel like real meters
    score = distance.toInt() + (coinsCollected * 50);
    onScoreUpdateCallback?.call();

    // 3. Spawning Logic
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnNextElement();
      // Interval decreases slightly with speed
      final speedFactor = baseSpeed / currentSpeed;
      _nextSpawnInterval = (1.2 + _random.nextDouble() * 1.5) * speedFactor;
      _nextSpawnInterval = _nextSpawnInterval.clamp(0.9, 2.5);
      _spawnTimer = _nextSpawnInterval;
    }
  }

  void _spawnNextElement() {
    final typeChoice = _random.nextDouble();
    final groundTop = canvasSize.y - groundHeight;
    final spawnX = canvasSize.x + 50;

    if (typeChoice < 0.65) {
      // A. Spawn Obstacle (65%)
      final obstacleChoice = _random.nextInt(3);
      switch (obstacleChoice) {
        case 0:
          // Cyber Train (futuristic bullet train car)
          // size: 240x70, position: groundTop - 70
          add(NeonObstacle(
            type: ObstacleType.cyberTrain,
            position: Vector2(spawnX, groundTop - 70),
            size: Vector2(240, 70),
          ));
          break;
        case 1:
          // Low Hurdle (neon safety barrier to jump over)
          // size: 60x35, position: groundTop - 35
          add(NeonObstacle(
            type: ObstacleType.lowHurdle,
            position: Vector2(spawnX, groundTop - 35),
            size: Vector2(60, 35),
          ));
          break;
        case 2:
          // High Barrier (overhead warning sign to slide under)
          // size: 65x80, position: groundTop - 80
          add(NeonObstacle(
            type: ObstacleType.highBarrier,
            position: Vector2(spawnX, groundTop - 80),
            size: Vector2(65, 80),
          ));
          break;
      }
    } else if (typeChoice < 0.90) {
      // B. Spawn Coin Patterns (25%)
      final pattern = _random.nextInt(3);
      if (pattern == 0) {
        // Flat Row of 3 coins on the ground
        for (int i = 0; i < 3; i++) {
          add(NeonCoin(
            position: Vector2(spawnX + (i * 45), groundTop - 35),
          ));
        }
      } else if (pattern == 1) {
        // Flat Row of 3 coins on top of trains (groundTop - 105)
        for (int i = 0; i < 3; i++) {
          add(NeonCoin(
            position: Vector2(spawnX + (i * 45), groundTop - 105),
          ));
        }
      } else {
        // Arch of 4 coins (Jump guide)
        add(NeonCoin(position: Vector2(spawnX, groundTop - 30)));
        add(NeonCoin(position: Vector2(spawnX + 40, groundTop - 80)));
        add(NeonCoin(position: Vector2(spawnX + 80, groundTop - 80)));
        add(NeonCoin(position: Vector2(spawnX + 120, groundTop - 30)));
      }
    } else {
      // C. Spawn Powerup (10%)
      final powerups = PowerupType.values;
      final selectedPowerup = powerups[_random.nextInt(powerups.length)];
      // Floating mid-air
      add(NeonPowerup(
        type: selectedPowerup,
        position: Vector2(spawnX, groundTop - 80),
      ));
    }
  }

  // --- Collection & Powerup Actions ---
  
  void collectCoin() {
    coinsCollected++;
  }

  void activateShield() {
    shieldTimer = 9.0;
  }

  void deactivateShield() {
    shieldTimer = 0;
  }

  void activateMagnet() {
    magnetTimer = 10.0;
  }

  void activateSpeedBoost() {
    speedBoostTimer = 6.0;
    currentSpeed = maxSpeed;
    // Grant player short invulnerability period after speed boost finishes
    player.triggerInvulnerability(speedBoostTimer + 1.0);
    
    // Screenslap on Speed Boost
    triggerShake(duration: 0.4, intensity: 8.0);
    triggerFlash(duration: 0.25, color: const Color(0xFF00F0FF)); // Cyan flash
  }

  void gameOver() {
    // Stop bgm, save high score
    AudioService().stopBgm();
    AudioService().playSfx('game_over');
    
    // Save high score
    final record = ScoreRecord(
      score: score,
      coins: coinsCollected,
      distance: distance,
      date: DateTime.now(),
    );
    StorageService().saveScore(record);
    
    onGameOverCallback?.call();
  }

  void restart() {
    // Reset state variables
    currentSpeed = baseSpeed;
    distance = 0;
    coinsCollected = 0;
    score = 0;
    
    shieldTimer = 0;
    magnetTimer = 0;
    speedBoostTimer = 0;
    
    _spawnTimer = 1.0;

    // Remove existing coins, obstacles, powerups
    children.whereType<NeonObstacle>().forEach((e) => e.removeFromParent());
    children.whereType<NeonCoin>().forEach((e) => e.removeFromParent());
    children.whereType<NeonPowerup>().forEach((e) => e.removeFromParent());

    // Reset player position and state
    player.state = RobotState.running;
    player.position = Vector2(100, player.groundY - CyberRobot.playerHeight);
    player.velocityY = 0;
    player.invulnerableTimer = 0;
    player.stopSliding();

    // Start BGM
    AudioService().playBgm();
  }

  void pauseGame() {
    pauseEngine();
    AudioService().stopBgm();
  }

  void resumeGame() {
    resumeEngine();
    AudioService().playBgm();
  }

  void triggerShake({double duration = 0.4, double intensity = 7.0}) {
    _shakeTimer = duration;
    _shakeIntensity = intensity;
  }

  void triggerFlash({double duration = 0.2, Color color = const Color(0xFFFF0055)}) {
    _flashTimer = duration;
    _maxFlashDuration = duration;
    _flashColor = color;
  }

  @override
  void render(Canvas canvas) {
    if (_shakeTimer > 0) {
      canvas.save();
      final dx = (_random.nextDouble() - 0.5) * 2 * _shakeIntensity;
      final dy = (_random.nextDouble() - 0.5) * 2 * _shakeIntensity;
      canvas.translate(dx, dy);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }

    // Render full screen flash overlay
    if (_flashTimer > 0) {
      final opacity = (_flashTimer / _maxFlashDuration).clamp(0.0, 1.0);
      final flashPaint = Paint()..color = _flashColor.withOpacity(opacity * 0.45);
      canvas.drawRect(Rect.fromLTWH(0, 0, canvasSize.x, canvasSize.y), flashPaint);
    }
  }
}
