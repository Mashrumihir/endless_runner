import 'package:flutter/material.dart';

class NeonColors {
  static const Color darkBg = Color(0xFF0A0015);
  static const Color darkCard = Color(0xFF140228);
  static const Color cyan = Color(0xFF00F0FF);
  static const Color pink = Color(0xFFFF007F);
  static const Color yellow = Color(0xFFFFEA00);
  static const Color green = Color(0xFF39FF14);
  static const Color white = Colors.white;
}

class NeonTheme {
  static TextStyle neonStyle({
    required Color color,
    required double fontSize,
    bool isBold = false,
    bool monospace = true,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontFamily: monospace ? 'Courier' : null,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: color,
      shadows: [
        Shadow(
          blurRadius: 8.0,
          color: color.withOpacity(0.8),
          offset: Offset.zero,
        ),
        Shadow(
          blurRadius: 20.0,
          color: color.withOpacity(0.4),
          offset: Offset.zero,
        ),
      ],
    );
  }

  static BoxDecoration neonBoxDecoration({
    required Color color,
    Color bgColor = NeonColors.darkCard,
    double borderRadius = 12.0,
    double borderWidth = 2.0,
  }) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: color, width: borderWidth),
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.2),
          blurRadius: 10,
          spreadRadius: 2,
        ),
        BoxShadow(
          color: color.withOpacity(0.1),
          blurRadius: 20,
          spreadRadius: -2,
        ),
      ],
    );
  }
}
