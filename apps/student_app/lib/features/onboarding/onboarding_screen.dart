import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _idx = 0;

  static const _pages = [
    (
      title: 'منهجك السوداني.. بخطوات ذكية',
      desc: 'دروس مرتبة، جداول مقارنة، و«دردشة أستاذ» باللهجة السودانية لتصل الفكرة من أول مرة.',
      icon: Icons.route_rounded,
      color: Color(0xFF1769AA),
    ),
    (
      title: 'اسأل «أستاذك» في أي وقت',
      desc: 'صوّر أي مسألة أو اسأل عن أي نقطة في الكتاب لتحصل على شرح مفصل وفق المنهج السوداني.',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFF123B63),
    ),
    (
      title: 'بطاقات ذكية + قاموس لكل باب',
      desc: 'أكثر من ٢٥٠ بطاقة مراجعة لكل مادة مع قاموس مفروز حسب الوحدات يثبت الحفظ بدون إنترنت.',
      icon: Icons.style_rounded,
      color: Color(0xFF00897B),
    ),
    (
      title: 'تدرّب، قِس مستواك، ثم تفوّق',
      desc: 'امتحانات الشهادة السابقة وتدريبات نهاية الدرس بتصحيح ذكي يكشف خطأك ويشرح لك الصواب.',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFD97706),
    ),
  ];

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('darb_seen_onboarding', true);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final page = _pages[_idx];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: DarbTheme.primaryBlue, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.school_rounded, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 8),
                          const Text('دَرْب | DARB', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                        ],
                      ),
                      TextButton(onPressed: _finish, child: const Text('تخطي')),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _ctrl,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _idx = i),
                      itemBuilder: (ctx, i) {
                        final item = _pages[i];
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: isDark ? 0.22 : 0.10),
                                shape: BoxShape.circle,
                                border: Border.all(color: item.color.withValues(alpha: 0.35), width: 2),
                              ),
                              child: Icon(item.icon, size: 70, color: item.color),
                            ),
                            const SizedBox(height: 36),
                            Text(
                              item.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              item.desc,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.7,
                                color: isDark ? Colors.white70 : const Color(0xFF5F778E),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _idx == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _idx == i ? page.color : page.color.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: page.color,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: () {
                        if (_idx < _pages.length - 1) {
                          _ctrl.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
                        } else {
                          _finish();
                        }
                      },
                      icon: Icon(_idx == _pages.length - 1 ? Icons.auto_awesome_rounded : Icons.arrow_back_rounded),
                      label: Text(_idx == _pages.length - 1 ? 'ابدأ رحلتك نحو التفوق' : 'التالي'),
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
}
