import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';
import 'study_tools_screen.dart';

class BetterVersionScreen extends StatefulWidget {
  const BetterVersionScreen({super.key});

  @override
  State<BetterVersionScreen> createState() => _BetterVersionScreenState();
}

class _BetterVersionScreenState extends State<BetterVersionScreen> {
  int _gardenDays = 0;

  @override
  void initState() {
    super.initState();
    _loadGarden();
  }

  Future<void> _loadGarden() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _gardenDays = p.getInt('garden_trees_count') ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نسخة أفضل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GardenChallengeScreen()))
                .then((_) => _loadGarden()),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: DarbTheme.primaryBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('🌱 تحدي حديقتي — 31 يوماً', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                      Chip(label: Text('$_gardenDays من 31')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('تحدي اليوم بانتظارك — اضغط لفتح شبكة الأيام وتنمية حديقتك', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(31, (i) {
                      final done = i < _gardenDays;
                      return Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: done ? Colors.green.withValues(alpha: 0.22) : Colors.grey.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: done ? Colors.green : Colors.transparent),
                        ),
                        child: Text(done ? '🌱' : '${i + 1}', style: const TextStyle(fontSize: 10)),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('مساحتك الخاصة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              _spaceCard(context, 'حاسب نفسك', Icons.fact_check_rounded, Colors.teal, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _SelfAccountabilityScreen()));
              }),
              const SizedBox(width: 8),
              _spaceCard(context, 'مصروفي', Icons.account_balance_wallet_rounded, Colors.amber.shade700, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ExpenseTrackerScreen()));
              }),
              const SizedBox(width: 8),
              _spaceCard(context, 'فضفضة', Icons.favorite_rounded, Colors.pink, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _PrivateJournalScreen()));
              }),
            ],
          ),
          const SizedBox(height: 20),
          const Text('القرب من الله', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _spiritualTile(context, 'الورد القرآني', 'متابعة وردك اليومي من كتاب الله', Icons.menu_book_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _QuranWirdScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'آية وأثر', 'آية قرآنية يومية وتدبّر قصير يلهمك', Icons.auto_awesome_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _AyahReflectionScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'المتشابهات', 'الآيات المتشابهة في القرآن الكريم والفروق بينها', Icons.compare_arrows_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _MutashabihatScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'أذكار المسلم', 'أذكار الصباح والمساء بعدّاد تفاعلي', Icons.wb_sunny_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _AdhkarScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'المسبحة', 'سبّح الله بعدّاد رقمي مريح', Icons.grain_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _TasbihScreen()));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _spaceCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _spiritualTile(BuildContext context, String title, String subtitle, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: DarbTheme.primaryBlue.withValues(alpha: 0.12),
        child: Icon(icon, color: DarbTheme.primaryBlue),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _SelfAccountabilityScreen extends StatefulWidget {
  const _SelfAccountabilityScreen();

  @override
  State<_SelfAccountabilityScreen> createState() => _SelfAccountabilityScreenState();
}

class _SelfAccountabilityScreenState extends State<_SelfAccountabilityScreen> {
  static const _items = [
    'أدّيت الصلوات الخمس في وقتها',
    'قرأت وردي اليومي من القرآن الكريم',
    'أتممت أذكار الصباح والمساء',
    'بررت والديّ ودعوت لهما',
    'التزمت بجدول المذاكرة دون تسويف',
    'حفظت لساني ووقتي عمّا لا ينفع',
  ];
  final List<bool> _checks = List.filled(6, false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final key = 'self_acc_${DateTime.now().year}_${DateTime.now().month}_${DateTime.now().day}';
    final raw = p.getString(key);
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      setState(() {
        for (var i = 0; i < _checks.length && i < list.length; i++) {
          _checks[i] = list[i] == true;
        }
      });
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    final key = 'self_acc_${DateTime.now().year}_${DateTime.now().month}_${DateTime.now().day}';
    await p.setString(key, jsonEncode(_checks));
  }

  @override
  Widget build(BuildContext context) {
    final done = _checks.where((e) => e).length;
    return Scaffold(
      appBar: AppBar(title: const Text('حاسب نفسك')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check_rounded, color: Colors.teal, size: 34),
              title: Text('تقييمك اليوم: $done من ${_items.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('«حاسبوا أنفسكم قبل أن تحاسبوا»'),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_items.length, (i) {
            return Card(
              child: CheckboxListTile(
                value: _checks[i],
                title: Text(_items[i]),
                onChanged: (v) {
                  setState(() => _checks[i] = v ?? false);
                  _save();
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ExpenseTrackerScreen extends StatefulWidget {
  const _ExpenseTrackerScreen();

  @override
  State<_ExpenseTrackerScreen> createState() => _ExpenseTrackerScreenState();
}

class _ExpenseTrackerScreenState extends State<_ExpenseTrackerScreen> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('darb_expenses');
    if (raw != null && mounted) {
      setState(() => _items = List<Map<String, dynamic>>.from(jsonDecode(raw)));
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('darb_expenses', jsonEncode(_items));
  }

  void _add() {
    final t = _titleCtrl.text.trim();
    final a = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (t.isEmpty || a <= 0) return;
    setState(() {
      _items.insert(0, {'title': t, 'amount': a, 'date': DateTime.now().toIso8601String().substring(0, 10)});
      _titleCtrl.clear();
      _amountCtrl.clear();
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    return Scaffold(
      appBar: AppBar(title: const Text('مصروفي')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              color: Colors.amber.withValues(alpha: 0.14),
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_rounded, color: Colors.amber),
                title: const Text('إجمالي المصروفات المسجلة'),
                trailing: Text('${total.toStringAsFixed(0)} ج.س', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(controller: _titleCtrl, decoration: const InputDecoration(hintText: 'البند (مواصلات، كتب...)', isDense: true, border: OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'المبلغ', isDense: true, border: OutlineInputBorder())),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('إضافة')),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (_, i) {
                  final it = _items[i];
                  return ListTile(
                    title: Text(it['title'].toString()),
                    subtitle: Text(it['date'].toString()),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${it['amount']} ج.س', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
                          onPressed: () {
                            setState(() => _items.removeAt(i));
                            _save();
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateJournalScreen extends StatefulWidget {
  const _PrivateJournalScreen();

  @override
  State<_PrivateJournalScreen> createState() => _PrivateJournalScreenState();
}

class _PrivateJournalScreenState extends State<_PrivateJournalScreen> {
  final _ctrl = TextEditingController();
  List<Map<String, String>> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('darb_fadfada');
    if (raw != null && mounted) {
      final list = jsonDecode(raw) as List;
      setState(() => _entries = list.map((e) => Map<String, String>.from(e)).toList());
    }
  }

  Future<void> _add() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    _ctrl.clear();
    setState(() => _entries.insert(0, {'text': txt, 'date': DateTime.now().toString().substring(0, 16)}));
    final p = await SharedPreferences.getInstance();
    await p.setString('darb_fadfada', jsonEncode(_entries));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فضفضة — مساحتك الآمنة')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('اكتب ما في خاطرك بحرية تامة؛ تُحفظ هذه الخواطر محلياً على جهازك فقط.', style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 10),
            TextField(
              controller: _ctrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'عبّر عن مشاعرك أو ضغوط المذاكرة...', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _add, child: const Text('حفظ في مذكرتي الخاصة')),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _entries.length,
                itemBuilder: (_, i) => Card(
                  child: ListTile(
                    title: Text(_entries[i]['text'] ?? ''),
                    subtitle: Text(_entries[i]['date'] ?? '', style: const TextStyle(fontSize: 11)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranWirdScreen extends StatefulWidget {
  const _QuranWirdScreen();

  @override
  State<_QuranWirdScreen> createState() => _QuranWirdScreenState();
}

class _QuranWirdScreenState extends State<_QuranWirdScreen> {
  int _pagesRead = 0;
  int _dailyGoal = 4;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _pagesRead = p.getInt('wird_pages_today') ?? 0;
      _dailyGoal = p.getInt('wird_daily_goal') ?? 4;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('wird_pages_today', _pagesRead);
    await p.setInt('wird_daily_goal', _dailyGoal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الورد القرآني')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text('تقدّمك في ورد اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: (_pagesRead / _dailyGoal).clamp(0.0, 1.0), minHeight: 10, borderRadius: BorderRadius.circular(8)),
                    const SizedBox(height: 10),
                    Text('قرأت $_pagesRead من $_dailyGoal صفحات اليوم', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            setState(() => _pagesRead++);
                            _save();
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('أتممت صفحة'),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () {
                            setState(() => _pagesRead = 0);
                            _save();
                          },
                          child: const Text('تصفير اليوم'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('الهدف اليومي (بالصفحات)'),
                trailing: DropdownButton<int>(
                  value: _dailyGoal,
                  items: [2, 4, 5, 10, 20].map((e) => DropdownMenuItem(value: e, child: Text('$e صفحات'))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _dailyGoal = v);
                      _save();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AyahReflectionScreen extends StatefulWidget {
  const _AyahReflectionScreen();

  @override
  State<_AyahReflectionScreen> createState() => _AyahReflectionScreenState();
}

class _AyahReflectionScreenState extends State<_AyahReflectionScreen> {
  static const _ayahs = [
    {
      'ayah': '﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾',
      'surah': 'سورة طه — الآية 114',
      'reflection': 'أعظم ما يُطلب زيادته هو العلم النافع؛ استعن بالله قبل كل جلسة مذاكرة.',
    },
    {
      'ayah': '﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾',
      'surah': 'سورة الشرح — الآية 6',
      'reflection': 'مهما بدا المنهج طويلاً أو صعباً، فإن التيسير يأتي مع الاستمرار والصبر.',
    },
    {
      'ayah': '﴿فَإِذَا عَزَمْتَ فَتَوَكَّلْ عَلَى اللَّهِ﴾',
      'surah': 'سورة آل عمران — الآية 159',
      'reflection': 'خطط بجدية، واعزم على الاجتهاد، ثم توكل على الله واترك النتائج لتوفيقه.',
    },
  ];
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final item = _ayahs[_idx];
    return Scaffold(
      appBar: AppBar(title: const Text('آية وأثر')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(item['ayah']!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, height: 1.7)),
                  const SizedBox(height: 10),
                  Text(item['surah']!, style: const TextStyle(color: Colors.amberAccent, fontSize: 13)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                    child: Text(item['reflection']!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.6)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => setState(() => _idx = (_idx + 1) % _ayahs.length),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('آية أخرى'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MutashabihatScreen extends StatefulWidget {
  const _MutashabihatScreen();

  @override
  State<_MutashabihatScreen> createState() => _MutashabihatScreenState();
}

class _MutashabihatScreenState extends State<_MutashabihatScreen> {
  final _searchCtrl = TextEditingController();
  static const _samples = [
    {
      'title': 'فبأي آلاء ربكما تكذبان',
      'a': 'سورة الرحمن — تكررت 31 مرة',
      'b': 'التمييز: تأتي بعد كل مشهد من مشاهد النعم أو العذاب في السورة.',
    },
    {
      'title': 'الذين آمنوا وعملوا الصالحات',
      'a': 'في البقرة: ﴿وَبَشِّرِ الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ﴾',
      'b': 'في العصر: ﴿إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ﴾',
    },
    {
      'title': 'أولئك على هدىً من ربهم',
      'a': 'البقرة (5): ﴿أُولَٰئِكَ عَلَىٰ هُدًى مِّن رَّبِّهِمْ ۖ وَأُولَٰئِكَ هُمُ الْمُفْلِحُونَ﴾',
      'b': 'لقمان (5): بنفس اللفظ تماماً في وصف المحسنين.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim();
    final filtered = q.isEmpty
        ? _samples
        : _samples.where((s) => s.values.any((v) => v.contains(q))).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المتشابهات في القرآن الكريم')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'ابحث عن آية أو موضع...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          ...filtered.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: DarbTheme.primaryBlue)),
                      const SizedBox(height: 6),
                      Text(item['a']!, style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 4),
                      Text(item['b']!, style: const TextStyle(height: 1.5, color: Colors.grey)),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _AdhkarScreen extends StatefulWidget {
  const _AdhkarScreen();

  @override
  State<_AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<_AdhkarScreen> {
  final List<Map<String, dynamic>> _adhkar = [
    {'text': 'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له', 'target': 1, 'count': 0},
    {'text': 'سبحان الله وبحمده', 'target': 100, 'count': 0},
    {'text': 'أستغفر الله وأتوب إليه', 'target': 100, 'count': 0},
    {'text': 'لا حول ولا قوة إلا بالله', 'target': 10, 'count': 0},
    {'text': 'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم', 'target': 7, 'count': 0},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أذكار المسلم')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _adhkar.length,
        itemBuilder: (_, i) {
          final item = _adhkar[i];
          final count = item['count'] as int;
          final target = item['target'] as int;
          final done = count >= target;
          return Card(
            color: done ? Colors.green.withValues(alpha: 0.1) : null,
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  if (count < target) item['count'] = count + 1;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['text'].toString(), style: const TextStyle(fontSize: 16, height: 1.6, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Chip(label: Text('$count / $target')),
                        const Spacer(),
                        Text(done ? 'تم بحمد الله ✓' : 'اضغط للتسبيح', style: TextStyle(color: done ? Colors.green : DarbTheme.primaryBlue, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TasbihScreen extends StatefulWidget {
  const _TasbihScreen();

  @override
  State<_TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<_TasbihScreen> {
  int _count = 0;
  String _dhikr = 'سبحان الله';
  static const _options = ['سبحان الله', 'الحمد لله', 'لا إله إلا الله', 'الله أكبر', 'أستغفر الله'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المسبحة الإلكترونية')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: _options.map((d) => ChoiceChip(
                  label: Text(d),
                  selected: _dhikr == d,
                  onSelected: (_) => setState(() => _dhikr = d),
                )).toList(),
              ),
              const SizedBox(height: 30),
              Text(_dhikr, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  setState(() => _count++);
                },
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                    boxShadow: [BoxShadow(color: DarbTheme.primaryBlue.withValues(alpha: 0.35), blurRadius: 20)],
                  ),
                  alignment: Alignment.center,
                  child: Text('$_count', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => setState(() => _count = 0),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تصفير العدّاد'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
