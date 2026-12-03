import 'package:flutter/material.dart';

class DarbTheme {
  static const Color primaryBlue = Color(0xFF1769AA);
  static const Color deepBlue = Color(0xFF123B63);
  static const Color lightBlue = Color(0xFFEAF3FB);
  static const Color background = Color(0xFFF7FAFD);
  static const Color textDark = Color(0xFF17324D);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          primary: primaryBlue,
          secondary: deepBlue,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: deepBlue,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardTheme(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFDCEAF7)),
          ),
        ),
      );
}
