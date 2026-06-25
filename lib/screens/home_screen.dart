import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game_screen.dart';
import 'leaderboard_screen.dart';
import 'auth_screen.dart';
import 'neon_theme.dart';
import '../services/storage_service.dart';
import '../services/audio_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  int _highScore = 0;
  bool _isSoundOn = true;

  @override
  void initState() {
    super.initState();
    
    // Pulse animation for Start Button
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadSettings();
    
    // Start Menu Ambient Music
    AudioService().playBgm();
  }

  void _loadSettings() {
    setState(() {
      _highScore = StorageService().getHighScore();
      _isSoundOn = StorageService().isSoundEnabled;
    });
  }

  void _toggleAudio() {
    AudioService().toggleSound();
    setState(() {
      _isSoundOn = StorageService().isSoundEnabled;
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Lock app to landscape for gaming experience
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    return Scaffold(
      backgroundColor: NeonColors.darkBg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0F011B),
              NeonColors.darkBg,
              const Color(0xFF07000E),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 30.0),
          child: Row(
            children: [
              // Left Panel: Title & Info
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "METRO",
                      style: NeonTheme.neonStyle(
                        color: NeonColors.pink,
                        fontSize: 48,
                        isBold: true,
                      ),
                    ),
                    Text(
                      "ESCAPE",
                      style: NeonTheme.neonStyle(
                        color: NeonColors.cyan,
                        fontSize: 32,
                        isBold: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: 150,
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [NeonColors.cyan, NeonColors.pink],
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    
                    // High Score Banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: NeonTheme.neonBoxDecoration(
                        color: NeonColors.yellow,
                        bgColor: Colors.black.withOpacity(0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "ACTIVE_PILOT: ${StorageService().getActivePilot() ?? 'GUEST'}",
                            style: NeonTheme.neonStyle(
                              color: NeonColors.yellow,
                              fontSize: 11,
                              isBold: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "PERSONAL_BEST_LOG:",
                            style: NeonTheme.neonStyle(
                              color: NeonColors.yellow.withOpacity(0.7),
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${_highScore.toString().padLeft(6, '0')} PTS",
                            style: NeonTheme.neonStyle(
                              color: NeonColors.yellow,
                              fontSize: 20,
                              isBold: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Vertical Divider line
              Container(
                width: 1.5,
                height: double.infinity,
                color: NeonColors.pink.withOpacity(0.3),
              ),
              const SizedBox(width: 40),

              // Right Panel: Action Buttons
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Start Game Button
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: _buildMenuButton(
                        text: "LAUNCH_RUN",
                        color: NeonColors.green,
                        icon: Icons.play_arrow,
                        onPressed: () {
                          AudioService().playSfx('click');
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (context) => const GameScreen()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Leaderboard Button
                    _buildMenuButton(
                      text: "DATABASE_LOGS",
                      color: NeonColors.cyan,
                      icon: Icons.leaderboard_outlined,
                      onPressed: () {
                        AudioService().playSfx('click');
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const LeaderboardScreen()),
                        ).then((_) => _loadSettings());
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Settings/Audio Toggle
                    _buildMenuButton(
                      text: _isSoundOn ? "AUDIO: ENABLED" : "AUDIO: MUTED",
                      color: _isSoundOn ? NeonColors.pink : Colors.grey,
                      icon: _isSoundOn ? Icons.volume_up : Icons.volume_off,
                      onPressed: () {
                        _toggleAudio();
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Disconnect/Logout Button
                    _buildMenuButton(
                      text: "DISCONNECT PILOT LINK",
                      color: NeonColors.yellow,
                      icon: Icons.logout,
                      onPressed: () async {
                        AudioService().playSfx('click');
                        final navigator = Navigator.of(context);
                        await StorageService().setActivePilot(null); // Clear session
                        navigator.pushReplacement(
                          MaterialPageRoute(builder: (context) => const AuthScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton({
    required String text,
    required Color color,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      height: 48,
      decoration: NeonTheme.neonBoxDecoration(
        color: color,
        bgColor: Colors.black.withOpacity(0.6),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          overlayColor: WidgetStateProperty.all(color.withOpacity(0.2)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      text,
                      style: NeonTheme.neonStyle(
                        color: color,
                        fontSize: 14,
                        isBold: true,
                      ),
                    ),
                  ],
                ),
                Icon(Icons.chevron_right, color: color.withOpacity(0.5), size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
