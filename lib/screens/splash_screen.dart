import 'dart:async';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'auth_screen.dart';
import 'neon_theme.dart';
import '../services/storage_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _flickerController;
  double _loadingProgress = 0.0;
  String _bootMessage = "INITIALIZING CORE SYSTEM...";
  Timer? _progressTimer;
  Timer? _bootTimer;

  @override
  void initState() {
    super.initState();
    
    // Title flicker animation
    _flickerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..repeat(reverse: true);

    // Initialize Services
    _initServices();
  }

  Future<void> _initServices() async {
    // Start loading bar increment
    _progressTimer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      setState(() {
        if (_loadingProgress < 1.0) {
          _loadingProgress += 0.01;
        } else {
          timer.cancel();
          _navigateToHome();
        }
      });
    });

    // Cycle through cyberpunk boot messages
    final messages = [
      "INITIALIZING NEON CORE...",
      "LOADING CYBERNETICS PROTOCOLS...",
      "SYNCHRONIZING AUDIO ENGINE...",
      "ESTABLISHING NEURAL LINK...",
      "SYSTEM OPERATIONAL. PRESS START.",
    ];
    int index = 0;
    _bootTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (index < messages.length - 1) {
        index++;
        setState(() {
          _bootMessage = messages[index];
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _navigateToHome() {
    final activePilot = StorageService().getActivePilot();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => activePilot != null
            ? const HomeScreen()
            : const AuthScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _flickerController.dispose();
    _progressTimer?.cancel();
    _bootTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NeonColors.darkBg,
      body: Center(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.2,
              colors: [
                const Color(0xFF140228),
                NeonColors.darkBg,
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 3),
              
              // Pulsing and flickering neon title
              AnimatedBuilder(
                animation: _flickerController,
                builder: (context, child) {
                  // Simulate random neon flickering
                  final opacity = 0.75 + (_flickerController.value * 0.25);
                  return Opacity(
                    opacity: opacity,
                    child: Column(
                      children: [
                        Text(
                          "METRO ESCAPE",
                          style: NeonTheme.neonStyle(
                            color: NeonColors.pink,
                            fontSize: 48,
                            isBold: true,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "N E O N   R U N N E R",
                          style: NeonTheme.neonStyle(
                            color: NeonColors.cyan,
                            fontSize: 16,
                            isBold: true,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
              
              const Spacer(flex: 2),

              // Loading system panel
              SizedBox(
                width: 350,
                child: Column(
                  children: [
                    // Booting status text
                    Text(
                      _bootMessage,
                      style: NeonTheme.neonStyle(
                        color: NeonColors.cyan.withOpacity(0.9),
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 15),
                    
                    // Neon loading progress bar
                    Container(
                      height: 10,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: NeonColors.cyan.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: (_loadingProgress * 100).toInt(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: NeonColors.cyan,
                                borderRadius: BorderRadius.circular(5),
                                boxShadow: [
                                  BoxShadow(
                                    color: NeonColors.cyan.withOpacity(0.7),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            flex: ((1.0 - _loadingProgress) * 100).toInt(),
                            child: const SizedBox(),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 10),
                    
                    // Loading percentage
                    Text(
                      "${(_loadingProgress * 100).toInt()}%",
                      style: NeonTheme.neonStyle(
                        color: NeonColors.yellow,
                        fontSize: 12,
                        isBold: true,
                      ),
                    ),
                  ],
                ),
              ),
              
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
