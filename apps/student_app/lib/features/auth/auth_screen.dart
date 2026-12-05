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
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text.trim();
    if (email.isEmpty || pass.length < 6) {
      setState(() => _error = 'يرجى إدخال بريد إلكتروني صحيح وكلمة مرور من 6 أحرف على الأقل.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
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
    } on PostgrestException catch (e) {
      setState(() => _error = 'خطأ في حفظ الملف الشخصي: ${e.message}');
    } catch (_) {
      setState(() => _error = 'تعذر الاتصال بالخادم، تأكد من الإنترنت.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('darb_guest_mode', false);
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'دَرْب | DARB',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: DarbTheme.deepBlue),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'طريقك نحو فهم أفضل ونتائج أقوى',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: DarbTheme.primaryBlue),
                    ),
                    const SizedBox(height: 20),
                    if (!_isLogin) ...[
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'الاسم الكامل', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'البريد الإلكتروني', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'كلمة المرور', border: OutlineInputBorder()),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: _loading
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_isLogin ? 'تسجيل الدخول' : 'إنشاء حساب جديد'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _signInWithGoogle,
                      icon: const Icon(Icons.g_mobiledata_rounded, size: 26, color: Colors.redAccent),
                      label: const Text('الدخول بحساب Google'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _loading ? null : _enterAsGuest,
                      icon: const Icon(Icons.person_outline_rounded, size: 18),
                      label: const Text('تصفح التطبيق كزائر الآن'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _isLogin = !_isLogin),
                      child: Text(_isLogin ? 'ليس لديك حساب؟ أنشئ حساباً الآن' : 'لديك حساب بالفعل؟ سجّل الدخول'),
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
}
