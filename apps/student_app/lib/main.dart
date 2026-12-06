import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/notifications/notification_service.dart';
import 'core/theme/darb_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  unawaited(NotificationService.init());
  runApp(const DarbApp());
}

class DarbApp extends StatefulWidget {
  const DarbApp({super.key});

  @override
  State<DarbApp> createState() => _DarbAppState();
}

class _DarbAppState extends State<DarbApp> {
  Locale _locale = const Locale('ar');
  ThemeMode _themeMode = ThemeMode.light;
  bool _showSplash = true;
  bool _seenOnboarding = true;
  bool _isGuest = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _themeMode = (prefs.getBool('darb_dark_mode') ?? false) ? ThemeMode.dark : ThemeMode.light;
        _isGuest = prefs.getBool('darb_guest_mode') ?? false;
        _seenOnboarding = prefs.getBool('darb_seen_onboarding') ?? false;
      });
    }
  }

  Future<void> _toggleTheme() async {
    final nextDark = _themeMode != ThemeMode.dark;
    setState(() => _themeMode = nextDark ? ThemeMode.dark : ThemeMode.light);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darb_dark_mode', nextDark);
  }

  void _toggleLocale() {
    setState(() {
      _locale = _locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar');
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (_showSplash) {
      home = const Scaffold(
        backgroundColor: DarbTheme.deepBlue,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.school_rounded, color: Colors.white, size: 64),
              SizedBox(height: 12),
              Text('دَرْب | DARB', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('طريقك نحو فهم أفضل ونتائج أقوى', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ),
      );
    } else if (!_seenOnboarding) {
      home = OnboardingScreen(onComplete: () => setState(() => _seenOnboarding = true));
    } else {
      home = StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, _) {
          final session = Supabase.instance.client.auth.currentSession;
          if (session == null && !_isGuest) {
            return AuthScreen(onGuestEnter: () => setState(() => _isGuest = true));
          }
          return HomeScreen(
            onToggleLocale: _toggleLocale,
            onToggleTheme: _toggleTheme,
            isDarkMode: _themeMode == ThemeMode.dark,
            onExitGuest: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('darb_guest_mode', false);
              if (mounted) setState(() => _isGuest = false);
            },
          );
        },
      );
    }

    return MaterialApp(
      title: 'دَرْب | DARB',
      debugShowCheckedModeBanner: false,
      theme: DarbTheme.lightTheme,
      darkTheme: DarbTheme.darkTheme,
      themeMode: _themeMode,
      locale: _locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: home),
    );
  }
}
