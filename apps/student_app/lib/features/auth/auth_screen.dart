import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

class AuthScreen extends StatefulWidget {
  final VoidCallback? onGuestEnter;
  const AuthScreen({super.key, this.onGuestEnter});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isLogin = true;
  bool _showEmailForm = false;
  bool _loading = false;
  String? _error;

  static const _hooks = [
    'سجّل الآن وافتح +250 بطاقة لكل مادة مجاناً',
    'أستاذك الذكي يشرح لك كل درس بالمنهج السوداني',
    'امتحانات الشهادة السابقة 2003–2022 جاهزة بانتظارك',
    'احفظ تقدمك وراجع دروسك حتى بدون إنترنت',
  ];
  int _hookIdx = 0;
  int _charIdx = 0;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _typingTimer = Timer.periodic(const Duration(milliseconds: 65), (_) {
      if (!mounted) return;
      final target = _hooks[_hookIdx];
      setState(() {
        if (_charIdx < target.length) {
          _charIdx++;
        } else {
          _charIdx = 0;
          _hookIdx = (_hookIdx + 1) % _hooks.length;
        }
      });
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text.trim();
    if (email.isEmpty || pass.length < 6) {
      setState(() => _error = 'يرجى إدخال بريد إلكتروني صحيح وكلمة مرور من 6 أحرف على الأقل.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final client = Supabase.instance.client;
      if (_isLogin) {
        await client.auth.signInWithPassword(email: email, password: pass);
      } else {
        final res = await client.auth.signUp(email: email, password: pass);
        if (res.user != null) {
          await client.from('profiles').upsert({
            'id': res.user!.id,
            'full_name': _nameCtrl.text.trim().isEmpty ? 'طالب دَرْب' : _nameCtrl.text.trim(),
            'role': 'student',
          });
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('darb_guest_mode', false);
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذر الاتصال بالخادم، تأكد من الإنترنت.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() { _loading = true; _error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('darb_guest_mode', false);
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'com.darb.edu://login-callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر فتح تسجيل الدخول بحساب Google.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enterAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darb_guest_mode', true);
    widget.onGuestEnter?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final typed = _hooks[_hookIdx].substring(0, _charIdx.clamp(0, _hooks[_hookIdx].length));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: DarbTheme.primaryBlue.withValues(alpha: 0.3), blurRadius: 18)],
                    ),
                    child: const Icon(Icons.school_rounded, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 14),
                  const Text('دَرْب | DARB', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: DarbTheme.primaryBlue.withValues(alpha: isDark ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$typed|',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF90CAF9) : DarbTheme.primaryBlue),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: isDark ? DarbTheme.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: isDark ? const Color(0xFF284768) : const Color(0xFFD9E7F4)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('سجّل الدخول للاستمرار', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DarbTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: _loading ? null : _signInWithGoogle,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                                child: const Text('G', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 15)),
                              ),
                              const SizedBox(width: 12),
                              const Text('تسجيل الدخول بواسطة Google', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _featureRow(Icons.menu_book_rounded, 'محتوى سوداني شامل ومنسّق'),
                        _featureRow(Icons.quiz_rounded, 'اختبارات الشهادة وتصحيح ذكي'),
                        _featureRow(Icons.trending_up_rounded, 'تتبع تقدمك من 0% إلى 100%'),
                        const Divider(height: 24),
                        TextButton.icon(
                          onPressed: () => setState(() => _showEmailForm = !_showEmailForm),
                          icon: Icon(_showEmailForm ? Icons.expand_less : Icons.email_outlined),
                          label: Text(_showEmailForm ? 'إخفاء نموذج البريد' : 'الدخول أو إنشاء حساب بالبريد الإلكتروني'),
                        ),
                        if (_showEmailForm) ...[
                          const SizedBox(height: 8),
                          if (!_isLogin) ...[
                            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
                            const SizedBox(height: 10),
                          ],
                          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
                          const SizedBox(height: 10),
                          TextField(controller: _passwordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                          ],
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            child: Text(_isLogin ? 'تسجيل الدخول' : 'إنشاء حساب جديد'),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _isLogin = !_isLogin),
                            child: Text(_isLogin ? 'ليس لديك حساب؟ أنشئ حساباً الآن' : 'لديك حساب بالفعل؟ سجّل الدخول'),
                          ),
                        ],
                        if (!_showEmailForm && _error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 12)),
                          ),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _enterAsGuest,
                          icon: const Icon(Icons.person_outline_rounded, size: 18),
                          label: const Text('تصفح التطبيق كزائر الآن'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: DarbTheme.primaryBlue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: DarbTheme.primaryBlue),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
