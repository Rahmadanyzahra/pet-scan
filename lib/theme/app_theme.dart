import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFFFFF0F3); // Light Pink Background
  static const Color accentColor = Color(0xFFFF4D7E); // Bright Pink
  static const Color secondaryColor = Color(0xFFFFE6EB); // Softer Pink
  static const Color successColor = Color(0xFFFF8FAB); // Light Pink
  static const Color warningColor = Color(0xFFFFB5C9); // Medium Pink
  static const Color errorColor = Color(0xFFFF6B8B); // Dark Pink
  static const Color textColor = Color(0xFF4A3F43); // Dark Gray with Pink tint
  static const Color cardColor = Colors.white;
  static const Color shadowColor = Color(0x1A000000); // 10% black

  static ThemeData get theme => ThemeData(
    primaryColor: primaryColor,
    scaffoldBackgroundColor: primaryColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: cardColor,
      elevation: 0,
      iconTheme: IconThemeData(color: accentColor),
      titleTextStyle: TextStyle(
        color: textColor,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: cardColor,
      selectedItemColor: accentColor,
      unselectedItemColor: Color(0xFFA0A0A0),
      elevation: 8,
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(color: textColor, fontWeight: FontWeight.bold),
      titleMedium: TextStyle(color: textColor, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: textColor),
      bodyMedium: TextStyle(color: textColor),
    ),
  );
}
