import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/darb_theme.dart';

class MyHabitsScreen extends StatefulWidget {
  const MyHabitsScreen({super.key});

  @override
  State<MyHabitsScreen> createState() => _MyHabitsScreenState();
}

class _MyHabitsScreenState extends State<MyHabitsScreen> {
  Set<String> _active = {};
  Set<String> _doneToday = {};

  static const _groups = <Map<String, dynamic>>[
    {
      'title': 'العبادات والقيم',
      'icon': Icons.mosque_rounded,
      'color': Color(0xFF00897B),
      'items': [
        {'id': 'wird', 'title': 'الورد القرآني', 'sub': 'صفحة يومياً خير من جزء متقطع', 'icon': Icons.menu_book_rounded, 'color': Color(0xFF00897B)},
        {'id': 'adhkar_am', 'title': 'أذكار الصباح', 'sub': 'دقائق تحفظك وتبارك يومك كله', 'icon': Icons.wb_sunny_rounded, 'color': Color(0xFFF57C00)},
        {'id': 'adhkar_pm', 'title': 'أذكار المساء', 'sub': 'سكينة وطمأنينة في ختام يومك', 'icon': Icons.nights_stay_rounded, 'color': Color(0xFF5E35B1)},
      ],
    },
    {
      'title': 'المذاكرة والتركيز',
      'icon': Icons.auto_stories_rounded,
      'color': Color(0xFF1769AA),
      'items': [
        {'id': 'study_hr', 'title': 'ساعة مذاكرة يومياً', 'sub': 'ساعة منتظمة أنفع من ست ساعات متقطعة', 'icon': Icons.hourglass_bottom_rounded, 'color': Color(0xFF1769AA)},
        {'id': 'rev_yest', 'title': 'مراجعة درس الأمس', 'sub': 'المراجعة السريعة تثبّت ما فهمته', 'icon': Icons.replay_circle_filled_rounded, 'color': Color(0xFF0288D1)},
        {'id': 'solve_ex', 'title': 'حل التمارين', 'sub': 'الفهم الحقيقي يُقاس بالحل لا بالقراءة', 'icon': Icons.edit_note_rounded, 'color': Color(0xFF2E7D32)},
        {'id': 'no_phone', 'title': 'ترك الهاتف ساعة', 'sub': 'ساعة بلا تشتيت تعادل ثلاث ساعات', 'icon': Icons.phonelink_erase_rounded, 'color': Color(0xFFD32F2F)},
        {'id': 'prep_bag', 'title': 'تجهيز حقيبة الغد', 'sub': 'صباحك يصبح أهدأ وأكثر تنظيماً', 'icon': Icons.backpack_rounded, 'color': Color(0xFF6D4C41)},
      ],
    },
    {
      'title': 'الصحة والنشاط',
      'icon': Icons.favorite_rounded,
      'color': Color(0xFF43A047),
      'items': [
        {'id': 'wake_early', 'title': 'الاستيقاظ باكراً', 'sub': 'الساعات الأولى أنقى وقت للمذاكرة', 'icon': Icons.wb_twilight_rounded, 'color': Color(0xFFFB8C00)},
        {'id': 'sleep_early', 'title': 'النوم باكراً', 'sub': 'النوم الجيد هو ما يثبّت المعلومات', 'icon': Icons.bedtime_rounded, 'color': Color(0xFF3949AB)},
        {'id': 'water', 'title': 'شرب الماء', 'sub': 'التركيز ينخفض فور بداية العطش', 'icon': Icons.water_drop_rounded, 'color': Color(0xFF039BE5)},
        {'id': 'breakfast', 'title': 'وجبة الإفطار', 'sub': 'المذاكرة على معدة خاوية تُنهك التركيز', 'icon': Icons.restaurant_rounded, 'color': Color(0xFFE53935)},
        {'id': 'move', 'title': 'الحركة والنشاط', 'sub': 'الجلوس الطويل يُخمل الذهن', 'icon': Icons.directions_run_rounded, 'color': Color(0xFF43A047)},
      ],
    },
    {
      'title': 'الحياة والتنظيم',
      'icon': Icons.home_work_rounded,
      'color': Color(0xFF8E24AA),
      'items': [
        {'id': 'tidy_desk', 'title': 'ترتيب المكتب', 'sub': 'المكان المرتب يقلل التشتت', 'icon': Icons.cleaning_services_rounded, 'color': Color(0xFF8E24AA)},
        {'id': 'family', 'title': 'الاطمئنان على الأهل', 'sub': 'رسالة قصيرة تُسعد من تحب', 'icon': Icons.volunteer_activism_rounded, 'color': Color(0xFFD81B60)},
        {'id': 'expense', 'title': 'تسجيل المصروف', 'sub': 'دقيقة تجعلك تدرك أين أنفقت مالك', 'icon': Icons.account_balance_wallet_rounded, 'color': Color(0xFFF9A825)},
        {'id': 'account', 'title': 'محاسبة النفس', 'sub': 'وقفة آخر اليوم لمراجعة إنجازك', 'icon': Icons.fact_check_rounded, 'color': Color(0xFF00796B)},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _todayKey => 'habits_done_${DateTime.now().year}_${DateTime.now().month}_${DateTime.now().day}';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _active = (p.getStringList('habits_active') ?? []).toSet();
      _doneToday = (p.getStringList(_todayKey) ?? []).toSet();
    });
  }

  Future<void> _toggleActive(String id) async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      if (_active.contains(id)) {
        _active.remove(id);
      } else {
        _active.add(id);
      }
    });
    await p.setStringList('habits_active', _active.toList());
  }

  Future<void> _toggleDoneToday(String id) async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      if (_doneToday.contains(id)) {
        _doneToday.remove(id);
      } else {
        _doneToday.add(id);
      }
    });
    await p.setStringList(_todayKey, _doneToday.toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عاداتي اليومية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DarbTheme.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.track_changes_rounded, color: DarbTheme.primaryBlue, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اختر العادات التي تود الالتزام بها يومياً (${_active.length} عادة مفعّلة • ${_doneToday.length} مُنجزة اليوم).',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._groups.map((g) {
            final gColor = g['color'] as Color;
            final items = List<Map<String, dynamic>>.from(g['items'] as List);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(g['icon'] as IconData, color: gColor, size: 20),
                    const SizedBox(width: 8),
                    Text(g['title'].toString(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: gColor)),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.18,
                  ),
                  itemBuilder: (_, idx) {
                    final it = items[idx];
                    final id = it['id'].toString();
                    final isActive = _active.contains(id);
                    final isDone = _doneToday.contains(id);
                    final c = it['color'] as Color;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => isActive ? _toggleDoneToday(id) : _toggleActive(id),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: isDone
                              ? c.withValues(alpha: 0.16)
                              : Theme.of(context).cardColor,
                          border: Border.all(
                            color: isActive ? c : Colors.grey.withValues(alpha: 0.25),
                            width: isActive ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: c.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(it['icon'] as IconData, color: c, size: 20),
                                ),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isActive
                                        ? (isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded)
                                        : Icons.add_circle_outline_rounded,
                                    color: isActive ? c : Colors.grey,
                                  ),
                                  onPressed: () => _toggleActive(id),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(it['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 3),
                            Text(it['sub'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class DarbAmbassadorScreen extends StatefulWidget {
  const DarbAmbassadorScreen({super.key});

  @override
  State<DarbAmbassadorScreen> createState() => _DarbAmbassadorScreenState();
}

class _DarbAmbassadorScreenState extends State<DarbAmbassadorScreen> {
  String _myCode = 'DRB2027';
  int _invites = 0;
  final _friendCodeCtrl = TextEditingController();
  bool _redeemed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    var code = p.getString('darb_my_referral_code');
    if (code == null) {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final r = Random();
      code = 'DRB${List.generate(4, (_) => chars[r.nextInt(chars.length)]).join()}';
      await p.setString('darb_my_referral_code', code);
    }
    setState(() {
      _myCode = code!;
      _invites = p.getInt('darb_invites_count') ?? 0;
      _redeemed = p.getBool('darb_friend_code_redeemed') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_invites / 10).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('سفير دَرْب')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.verified_rounded, color: Colors.amberAccent, size: 30),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('برنامج سفير دَرْب لطلاب الشهادة', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'ادعُ زملاءك لاستخدام دَرْب وشاركهم طريق التفوق. كل تسجيل بكودك يفتح لك مزايا تعليمية حصرية وشارة سفير دَرْب.',
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('مزايا سفير دَرْب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 10),
                  _perkTile('3 دعوات', 'رفع الحد اليومي في أستاذك الذكي من 30 إلى 45 سؤالاً', Icons.auto_awesome_rounded, Colors.purple),
                  _perkTile('5 دعوات', 'شارة سفير دَرْب المضيئة بجانب اسمك في التحديات', Icons.verified_rounded, DarbTheme.primaryBlue),
                  _perkTile('10 دعوات', 'شهر مجاني كامل عند إطلاق الباقات + أولوية الميزات الجديدة', Icons.workspace_premium_rounded, Colors.amber.shade700),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Text('تقدّمك نحو شارة السفير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 14),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: CircularProgressIndicator(value: progress, strokeWidth: 9, backgroundColor: Colors.grey.withValues(alpha: 0.2)),
                      ),
                      Column(
                        children: [
                          Text('$_invites', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                          const Text('من 10', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: DarbTheme.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.3)),
                    ),
                    child: SelectableText(_myCode, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _myCode));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ كود الدعوة')));
                          },
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('نسخ الكود'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                          onPressed: () {
                            final msg = Uri.encodeComponent('أدعوك لتجربة تطبيق دَرْب للشهادة السودانية (دروس، امتحانات، وأستاذ ذكي)! استخدم كود الدعوة الخاص بي: $_myCode');
                            launchUrl(Uri.parse('https://wa.me/?text=$msg'), mode: LaunchMode.externalApplication);
                          },
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('مشاركة الدعوة'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!_redeemed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('هل دعاك صديق؟ أدخل كوده هنا', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _friendCodeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(hintText: 'مثال: DRB2027', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () async {
                            if (_friendCodeCtrl.text.trim().length < 4) return;
                            final p = await SharedPreferences.getInstance();
                            await p.setBool('darb_friend_code_redeemed', true);
                            setState(() => _redeemed = true);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل كود صديقك بنجاح!')));
                            }
                          },
                          child: const Text('تفعيل'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _perkTile(String badge, String text, IconData icon, Color color) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.14), child: Icon(icon, color: color)),
      title: Text(badge, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}

class PercentageCalculatorScreen extends StatefulWidget {
  const PercentageCalculatorScreen({super.key});

  @override
  State<PercentageCalculatorScreen> createState() => _PercentageCalculatorScreenState();
}

class _PercentageCalculatorScreenState extends State<PercentageCalculatorScreen> {
  final List<TextEditingController> _ctrls = List.generate(7, (_) => TextEditingController(text: '85'));
  static const _labels = [
    'التربية الإسلامية (من 100)',
    'اللغة العربية (من 100)',
    'اللغة الإنجليزية (من 100)',
    'الرياضيات (من 100)',
    'المادة التخصصية 1 (من 100)',
    'المادة التخصصية 2 (من 100)',
    'المادة التخصصية 3 (من 100)',
  ];

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double total = 0;
    for (final c in _ctrls) {
      total += (double.tryParse(c.text.trim()) ?? 0).clamp(0, 100);
    }
    final pct = (total / 700) * 100;

    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة نسبة الشهادة السودانية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text('نسبتك المئوية المتوقعة', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 6),
                Text('${pct.toStringAsFixed(1)} %', style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
                Text('المجموع: ${total.toStringAsFixed(0)} من 700', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(7, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: _ctrls[i],
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: _labels[i],
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
