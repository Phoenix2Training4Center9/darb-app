import 'package:flutter/material.dart';

class DarbTheme {
  static const Color primaryBlue = Color(0xFF1769AA);
  static const Color deepBlue = Color(0xFF123B63);
  static const Color lightBlue = Color(0xFFEAF3FB);
  static const Color background = Color(0xFFF7FAFD);
  static const Color textDark = Color(0xFF17324D);

  static const Color darkBg = Color(0xFF0D1B2A);
  static const Color darkCard = Color(0xFF162638);
  static const Color darkAccent = Color(0xFF64B5F6);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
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
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          brightness: Brightness.dark,
          primary: darkAccent,
          secondary: primaryBlue,
          surface: darkCard,
        ),
        scaffoldBackgroundColor: darkBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: darkCard,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
      );
}
