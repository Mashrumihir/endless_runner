import 'dart:async';
import 'dart:ui';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'neon_theme.dart';
import '../game/neon_runner_game.dart';
import 'home_screen.dart';
import '../services/storage_service.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late NeonRunnerGame _game;

  @override
  void initState() {
    super.initState();
    _game = NeonRunnerGame();
    
    // Wire game events to update overlay states
    _game.onGameOverCallback = () {
      _game.overlays.add('GameOver');
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NeonColors.darkBg,
      body: SafeArea(
        child: GameWidget<NeonRunnerGame>(
          game: _game,
          overlayBuilderMap: {
            'HUD': (context, game) => HUDOverlay(game: game),
            'Pause': (context, game) => PauseOverlay(game: game),
            'GameOver': (context, game) => GameOverOverlay(game: game),
          },
          initialActiveOverlays: const ['HUD'],
        ),
      ),
    );
  }
}

// ================= HUD OVERLAY =================
class HUDOverlay extends StatefulWidget {
  final NeonRunnerGame game;
  const HUDOverlay({super.key, required this.game});

  @override
  State<HUDOverlay> createState() => _HUDOverlayState();
}

class _HUDOverlayState extends State<HUDOverlay> {
  Timer? _hudTimer;
  bool _showTutorial = true;

  @override
  void initState() {
    super.initState();
    // Periodically update HUD elements (score, distance, powerup timers)
    _hudTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (mounted) {
        setState(() {});
      }
    });

    // Hide controls tutorial overlay after 3.5 seconds
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        setState(() {
          _showTutorial = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _hudTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;

    return Stack(
      children: [
        // 1. Controls Tutorial Overlay (shown at start)
        if (_showTutorial && game.distance < 15.0)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: Colors.black.withOpacity(0.3),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.keyboard_arrow_down, color: NeonColors.pink, size: 48),
                            Text(
                              "TAP LEFT SIDE\nTO SLIDE",
                              style: NeonTheme.neonStyle(color: NeonColors.pink, fontSize: 14, isBold: true),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 1.5,
                      color: Colors.white24,
                    ),
                    Expanded(
                      child: Container(
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.keyboard_arrow_up, color: NeonColors.cyan, size: 48),
                            Text(
                              "TAP RIGHT SIDE\nTO JUMP",
                              style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 14, isBold: true),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // 2. HUD Top Bar
        Positioned(
          top: 15,
          left: 15,
          right: 15,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Stats Box
              Row(
                children: [
                  _buildStatItem("SCORE:", game.score.toString().padLeft(6, '0'), NeonColors.yellow),
                  const SizedBox(width: 15),
                  _buildStatItem("COINS:", game.coinsCollected.toString().padLeft(3, '0'), NeonColors.green),
                  const SizedBox(width: 15),
                  _buildStatItem("DIST:", "${game.distance.toInt()}m", NeonColors.cyan),
                ],
              ),

              // Pause Button
              Container(
                decoration: NeonTheme.neonBoxDecoration(color: NeonColors.pink, borderRadius: 8, borderWidth: 1.5),
                child: IconButton(
                  icon: const Icon(Icons.pause, color: NeonColors.pink),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  onPressed: () {
                    game.pauseGame();
                    game.overlays.add('Pause');
                  },
                ),
              ),
            ],
          ),
        ),

        // 3. Active Powerups (Top-Middle status bars)
        Positioned(
          top: 70,
          left: 15,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (game.isShieldActive)
                _buildPowerupBar("SHIELD", game.shieldTimer, 9.0, NeonColors.cyan),
              if (game.isMagnetActive)
                _buildPowerupBar("MAGNET", game.magnetTimer, 10.0, NeonColors.yellow),
              if (game.isSpeedBoostActive)
                _buildPowerupBar("SPEED BOOST", game.speedBoostTimer, 6.0, NeonColors.pink),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: NeonTheme.neonBoxDecoration(
        color: color,
        bgColor: Colors.black.withOpacity(0.5),
        borderRadius: 8,
        borderWidth: 1.5,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: NeonTheme.neonStyle(color: color.withOpacity(0.8), fontSize: 11)),
          const SizedBox(width: 6),
          Text(value, style: NeonTheme.neonStyle(color: color, fontSize: 13, isBold: true)),
        ],
      ),
    );
  }

  Widget _buildPowerupBar(String label, double val, double maxVal, Color color) {
    double widthPercent = (val / maxVal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Container(
        width: 140,
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          border: Border.all(color: color.withOpacity(0.5), width: 1.0),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Text(label, style: NeonTheme.neonStyle(color: color, fontSize: 8, isBold: true)),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: (widthPercent * 100).toInt(),
                      child: Container(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: ((1.0 - widthPercent) * 100).toInt(),
                      child: const SizedBox(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= PAUSE OVERLAY =================
class PauseOverlay extends StatelessWidget {
  final NeonRunnerGame game;
  const PauseOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(24.0),
          decoration: NeonTheme.neonBoxDecoration(
            color: NeonColors.cyan,
            bgColor: NeonColors.darkCard.withOpacity(0.85),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "RUN_PAUSED",
                style: NeonTheme.neonStyle(color: NeonColors.cyan, fontSize: 24, isBold: true),
              ),
              const SizedBox(height: 10),
              Text(
                "SYSTEMS HIBERNATING",
                style: NeonTheme.neonStyle(color: NeonColors.cyan.withOpacity(0.6), fontSize: 11),
              ),
              const SizedBox(height: 25),
              
              _buildOverlayButton(
                text: "RESUME_RUN",
                color: NeonColors.green,
                onPressed: () {
                  game.overlays.remove('Pause');
                  game.resumeGame();
                },
              ),
              const SizedBox(height: 12),
              
              _buildOverlayButton(
                text: "REBOOT_SYSTEM",
                color: NeonColors.yellow,
                onPressed: () {
                  game.overlays.remove('Pause');
                  game.restart();
                  game.resumeGame();
                },
              ),
              const SizedBox(height: 12),
              
              _buildOverlayButton(
                text: "ABORT_TO_BASE",
                color: NeonColors.pink,
                onPressed: () {
                  game.overlays.remove('Pause');
                  game.resumeGame(); // resume engine threads
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayButton({
    required String text,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      height: 42,
      decoration: NeonTheme.neonBoxDecoration(
        color: color,
        bgColor: Colors.black.withOpacity(0.5),
        borderRadius: 8,
        borderWidth: 1.5,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Center(
            child: Text(
              text,
              style: NeonTheme.neonStyle(color: color, fontSize: 13, isBold: true),
            ),
          ),
        ),
      ),
    );
  }
}

// ================= GAME OVER OVERLAY =================
class GameOverOverlay extends StatelessWidget {
  final NeonRunnerGame game;
  const GameOverOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final bool isNewHighScore = game.score > 0 && game.score >= StorageService().getHighScore();

    return Center(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(24.0),
          decoration: NeonTheme.neonBoxDecoration(
            color: NeonColors.pink,
            bgColor: NeonColors.darkCard.withOpacity(0.9),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "FATAL_SYSTEM_ERROR",
                style: NeonTheme.neonStyle(color: NeonColors.pink, fontSize: 24, isBold: true),
              ),
              const SizedBox(height: 6),
              Text(
                "RUNNER CRASHED. CONNECTIVITY TERMINATED.",
                style: NeonTheme.neonStyle(color: NeonColors.pink.withOpacity(0.7), fontSize: 10),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              if (isNewHighScore)
                Padding(
                  padding: const EdgeInsets.only(bottom: 15.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: NeonTheme.neonBoxDecoration(
                      color: NeonColors.yellow,
                      bgColor: const Color(0xFF282500),
                      borderRadius: 6,
                      borderWidth: 1.0,
                    ),
                    child: Text(
                      "NEW HIGHSCORE LOGGED!",
                      style: NeonTheme.neonStyle(color: NeonColors.yellow, fontSize: 12, isBold: true),
                    ),
                  ),
                ),

              // Score Breakdown Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  border: Border.all(color: NeonColors.pink.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _buildBreakdownRow("TOTAL SCORE:", "${game.score} PTS", NeonColors.yellow),
                    const SizedBox(height: 8),
                    _buildBreakdownRow("DISTANCE RUN:", "${game.distance.toInt()} M", NeonColors.cyan),
                    const SizedBox(height: 8),
                    _buildBreakdownRow("COINS COLLECTED:", "${game.coinsCollected} COINS", NeonColors.green),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: _buildOverlayButton(
                      text: "RESPAWN",
                      color: NeonColors.green,
                      onPressed: () {
                        game.overlays.remove('GameOver');
                        game.restart();
                      },
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildOverlayButton(
                      text: "EXIT_TO_BASE",
                      color: NeonColors.cyan,
                      onPressed: () {
                        game.overlays.remove('GameOver');
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (context) => const HomeScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: NeonTheme.neonStyle(color: Colors.white60, fontSize: 11),
        ),
        Text(
          value,
          style: NeonTheme.neonStyle(color: color, fontSize: 13, isBold: true),
        ),
      ],
    );
  }

  Widget _buildOverlayButton({
    required String text,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 44,
      decoration: NeonTheme.neonBoxDecoration(
        color: color,
        bgColor: Colors.black.withOpacity(0.5),
        borderRadius: 8,
        borderWidth: 1.5,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Center(
            child: Text(
              text,
              style: NeonTheme.neonStyle(color: color, fontSize: 13, isBold: true),
            ),
          ),
        ),
      ),
    );
  }
}
