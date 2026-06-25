import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'neon_theme.dart';
import '../services/storage_service.dart';
import '../services/audio_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isSignUp = false; // Toggle between Login and Signup
  String _errorMessage = "";
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      AudioService().playSfx('crash');
      setState(() {
        _errorMessage = "FIELDS CANNOT BE EMPTY";
      });
      return;
    }

    final storage = StorageService();
    bool success = false;

    if (_isSignUp) {
      success = await storage.registerPilot(username, password);
      if (!success) {
        AudioService().playSfx('crash');
        setState(() {
          _errorMessage = "PILOT ID ALREADY TAKEN";
        });
      } else {
        AudioService().playSfx('powerup_shield');
        _navigateToHome();
      }
    } else {
      success = await storage.authenticatePilot(username, password);
      if (!success) {
        AudioService().playSfx('crash');
        setState(() {
          _errorMessage = "ACCESS DENIED: INVALID KEY";
        });
      } else {
        AudioService().playSfx('powerup_shield');
        _navigateToHome();
      }
    }
  }

  void _playAsGuest() async {
    AudioService().playSfx('click');
    await StorageService().setActivePilot(null); // Clear session (acts as guest)
    _navigateToHome();
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = _isSignUp ? "INITIALIZE PILOT" : "PILOT SIGN IN";
    final submitButtonText = _isSignUp ? "CREATE_PILOT" : "ESTABLISH_LINK";
    final toggleText = _isSignUp 
        ? "ALREADY IN REGISTRY? SIGN IN" 
        : "NEW PILOT? CREATE CREDENTIALS";

    final themeColor = _isSignUp ? NeonColors.pink : NeonColors.cyan;

    return Scaffold(
      backgroundColor: NeonColors.darkBg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFF0F011B),
              NeonColors.darkBg,
              Color(0xFF07000E),
            ],
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
            child: Center(
              child: Container(
                width: 480,
                padding: const EdgeInsets.all(32.0),
                decoration: NeonTheme.neonBoxDecoration(
                  color: themeColor,
                  bgColor: NeonColors.darkCard.withOpacity(0.85),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Glowing Icon Header
                    Icon(
                      _isSignUp ? Icons.person_add_alt_1 : Icons.admin_panel_settings,
                      color: themeColor,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    
                    // Title
                    Text(
                      titleText,
                      style: NeonTheme.neonStyle(color: themeColor, fontSize: 22, isBold: true),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "CENTRAL METRO SECURE COMMUNICATIONS LINK",
                      style: NeonTheme.neonStyle(color: themeColor.withOpacity(0.5), fontSize: 9),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 25),

                    // Username Input
                    _buildTextField(
                      controller: _usernameController,
                      label: "PILOT CALLSIGN / USERNAME",
                      icon: Icons.face,
                      color: themeColor,
                    ),
                    const SizedBox(height: 20),

                    // Password Input
                    _buildTextField(
                      controller: _passwordController,
                      label: "ENCRYPTION KEY / PASSWORD",
                      icon: Icons.key,
                      color: themeColor,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          color: themeColor.withOpacity(0.6),
                          size: 18,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Error Message
                    if (_errorMessage.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(
                          "SYSTEM_WARN: $_errorMessage",
                          style: NeonTheme.neonStyle(color: NeonColors.yellow, fontSize: 11, isBold: true),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    const SizedBox(height: 15),

                    // Submit Button
                    Container(
                      width: double.infinity,
                      height: 48,
                      decoration: NeonTheme.neonBoxDecoration(
                        color: themeColor,
                        bgColor: Colors.black.withOpacity(0.5),
                        borderRadius: 8,
                        borderWidth: 1.5,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            AudioService().playSfx('click');
                            _submit();
                          },
                          child: Center(
                            child: Text(
                              submitButtonText,
                              style: NeonTheme.neonStyle(color: themeColor, fontSize: 13, isBold: true),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Toggle mode button
                    TextButton(
                      onPressed: () {
                        AudioService().playSfx('click');
                        setState(() {
                          _isSignUp = !_isSignUp;
                          _errorMessage = "";
                          _usernameController.clear();
                          _passwordController.clear();
                        });
                      },
                      child: Text(
                        toggleText,
                        style: NeonTheme.neonStyle(
                          color: Colors.white60,
                          fontSize: 10,
                          monospace: false,
                        ),
                      ),
                    ),

                    // Divider line
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Row(
                        children: [
                          Expanded(child: Divider(color: themeColor.withOpacity(0.2), thickness: 1)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10.0),
                            child: Text("OR", style: NeonTheme.neonStyle(color: Colors.white24, fontSize: 9)),
                          ),
                          Expanded(child: Divider(color: themeColor.withOpacity(0.2), thickness: 1)),
                        ],
                      ),
                    ),

                    // Play as Guest Button
                    TextButton(
                      onPressed: _playAsGuest,
                      child: Text(
                        "BYPASS_LINK (PLAY AS GUEST)",
                        style: NeonTheme.neonStyle(
                          color: NeonColors.green,
                          fontSize: 11,
                          isBold: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color color,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: NeonTheme.neonStyle(color: color.withOpacity(0.7), fontSize: 10),
        ),
        const SizedBox(height: 6),
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            border: Border.all(color: color.withOpacity(0.4), width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            style: NeonTheme.neonStyle(color: Colors.white, fontSize: 13),
            cursorColor: color,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              prefixIcon: Icon(icon, color: color.withOpacity(0.7), size: 16),
              suffixIcon: suffixIcon,
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
