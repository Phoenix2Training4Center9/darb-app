import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../../core/widgets/formatted_ai_view.dart';
import '../academy/academy_screen.dart';
import '../exams/exam_screen.dart';

class RevisionPlanScreen extends StatefulWidget {
  const RevisionPlanScreen({super.key});

  @override
  State<RevisionPlanScreen> createState() => _RevisionPlanScreenState();
}

class _RevisionPlanScreenState extends State<RevisionPlanScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final cats = [
      {'id': 'all', 'label': 'الكل'},
      {'id': 'memorize', 'label': 'احفظ'},
      {'id': 'review', 'label': 'راجع وثبّت'},
      {'id': 'mistakes', 'label': 'تعلّم من الخطأ'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('الحفظ والمراجعة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('8 أدوات ذكية — راجع ما ذاكرته وثبّت معلوماتك قبل الامتحان', style: TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: cats.map((c) {
                final sel = _filter == c['id'];
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(c['label']!),
                    selected: sel,
                    onSelected: (_) => setState(() => _filter = c['id']!),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (_filter == 'all' || _filter == 'memorize') ...[
            const Text('احفظ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                _toolCard(context, 'ذاكر معي', 'جلسة جزء بجزء بسؤال وتصحيح', Icons.school_rounded, DarbTheme.primaryBlue, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _StudyWithMeScreen()));
                }),
                _toolCard(context, 'ثبّت درسك', 'افهم المهم وحلّ حتى يثبت الدرس', Icons.verified_rounded, Colors.teal, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _SolidifyLessonScreen()));
                }),
                _toolCard(context, 'حفظ الكلمات', 'تدرّب على حفظ الكلمات والمصطلحات', Icons.translate_rounded, Colors.indigo, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _MyWordsScreen()));
                }),
                _toolCard(context, 'غطِّ وتذكّر', 'غطِّ المعلومة وحاول استرجاعها', Icons.visibility_off_rounded, Colors.purple, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _CoverAndRecallScreen()));
                }),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (_filter == 'all' || _filter == 'review') ...[
            const Text('راجع وثبّت', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                _toolCard(context, 'مراجعة على فترات', 'تثبيت المعلومة وسؤال «هل أنت متأكد؟»', Icons.push_pin_rounded, Colors.deepOrange, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _SpacedRecallScreen()));
                }),
                _toolCard(context, 'مراجعة اليوم', 'كل البطاقات المستحقة اليوم تلقائياً', Icons.today_rounded, Colors.blueGrey, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _TodayReviewScreen()));
                }),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (_filter == 'all' || _filter == 'mistakes') ...[
            const Text('تعلّم من الخطأ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                _toolCard(context, 'أخطاء شائعة في الدرس', 'أبرز ما يقع فيه الطلاب وكيف تتفاداه', Icons.warning_amber_rounded, Colors.amber.shade800, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _CommonTrapsScreen()));
                }),
                _toolCard(context, 'راجع أخطاءك', 'دفتر أخطائي وسلّم الإتقان الثلاثي', Icons.checklist_rtl_rounded, Colors.redAccent, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MistakeBankScreen()));
                }),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lightbulb_rounded, color: Colors.amber),
                SizedBox(width: 10),
                Expanded(
                  child: Text('لا تدري من أين تبدأ؟ ابدأ بـ «ذاكر معي»', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolCard(BuildContext context, String title, String sub, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 22),
              ),
              const Spacer(),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              const SizedBox(height: 3),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudyWithMeScreen extends StatefulWidget {
  const _StudyWithMeScreen();

  @override
  State<_StudyWithMeScreen> createState() => _StudyWithMeScreenState();
}

class _StudyWithMeScreenState extends State<_StudyWithMeScreen> {
  int _minutes = 40;
  String _goal = 'فهم';
  String _level = 'عادي';
  bool _sourceOnly = true;
  final _contentCtrl = TextEditingController();
  String _aiOutput = '';
  bool _loading = false;

  Future<void> _startSession() async {
    final txt = _contentCtrl.text.trim();
    if (txt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل نص الدرس أو الفكرة أولاً')));
      return;
    }
    setState(() => _loading = true);
    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) {
        setState(() {
          _aiOutput = 'يرجى تسجيل الدخول لاستخدام الجلسة التفاعلية بالذكاء الاصطناعي.';
          _loading = false;
        });
        return;
      }
      final res = await http.post(
        Uri.parse('https://darb-app-five.vercel.app/api/ai'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({
          'mode': 'study_with_me',
          'prompt': 'المدة: $_minutes دقيقة، الهدف: $_goal، المستوى: $_level، ${_sourceOnly ? "التزم بالمصدر المرسل فقط" : "توسع في الشرح"}. المحتوى:\n$txt',
        }),
      );
      final data = jsonDecode(res.body);
      setState(() => _aiOutput = data['reply']?.toString() ?? data['error']?.toString() ?? '');
    } catch (_) {
      setState(() => _aiOutput = 'تعذر الاتصال بالخادم، تأكد من الإنترنت.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ذاكر معي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('كم دقيقة متاحة لديك؟', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [20, 40, 60].map((m) => ChoiceChip(label: Text('$m دقيقة'), selected: _minutes == m, onSelected: (_) => setState(() => _minutes = m))).toList(),
          ),
          const SizedBox(height: 12),
          const Text('ما هدفك من الجلسة؟', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ['فهم', 'مراجعة', 'حفظ', 'امتحان'].map((g) => ChoiceChip(label: Text(g), selected: _goal == g, onSelected: (_) => setState(() => _goal = g))).toList(),
          ),
          const SizedBox(height: 12),
          const Text('المستوى', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ['سهل', 'عادي', 'مكثّف'].map((l) => ChoiceChip(label: Text(l), selected: _level == l, onSelected: (_) => setState(() => _level = l))).toList(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_sourceOnly ? 'من مصدري فقط' : 'توسّع وافهم أكثر: مفعّل'),
            value: _sourceOnly,
            onChanged: (v) => setState(() => _sourceOnly = v),
          ),
          TextField(
            controller: _contentCtrl,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'الصق نص الدرس أو الفقرة التي تود مذاكرتها...', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _loading ? null : _startSession,
            icon: const Icon(Icons.play_arrow_rounded),
            label: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('ابدأ الجلسة التفاعلية'),
          ),
          if (_aiOutput.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(child: Padding(padding: const EdgeInsets.all(14), child: FormattedAiView(content: _aiOutput))),
          ],
        ],
      ),
    );
  }
}

class _SolidifyLessonScreen extends StatelessWidget {
  const _SolidifyLessonScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ثبّت درسك')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: DarbTheme.primaryBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('هل أخذت درساً اليوم؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('لنثبّته خطوة بخطوة: نفهمه، نستخرج المهم، ونحل عليه حتى يثبت تماماً.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded, color: DarbTheme.primaryBlue, size: 30),
              title: const Text('من «منهجي»', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('اختر المادة والدرس مباشرة — الأسرع'),
              trailing: const Chip(label: Text('الأسرع')),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('اختر المادة')), body: const AcademyScreen()))),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: Colors.teal, size: 30),
              title: const Text('تصوير صفحات الدرس', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('صوّر الصفحة من الكتاب أو الملزمة'),
              onTap: () async {
                await ImagePicker().pickImage(source: ImageSource.camera);
                if (context.mounted) {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _StudyWithMeScreen()));
                }
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.note_add_rounded, color: Colors.indigo, size: 30),
              title: const Text('لصق نص الدرس أو التلخيص', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('ابدأ جلسة تثبيت فورية على نصك'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _StudyWithMeScreen())),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyWordsScreen extends StatefulWidget {
  const _MyWordsScreen();

  @override
  State<_MyWordsScreen> createState() => _MyWordsScreenState();
}

class _MyWordsScreenState extends State<_MyWordsScreen> {
  final _wordCtrl = TextEditingController();
  final _meaningCtrl = TextEditingController();
  List<Map<String, String>> _words = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('darb_my_words');
    if (raw != null && mounted) {
      setState(() => _words = (jsonDecode(raw) as List).map((e) => Map<String, String>.from(e)).toList());
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('darb_my_words', jsonEncode(_words));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('كلماتي — حفظ المصطلحات')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: TextField(controller: _wordCtrl, decoration: const InputDecoration(hintText: 'الكلمة / المصطلح', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _meaningCtrl, decoration: const InputDecoration(hintText: 'المعنى', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    if (_wordCtrl.text.trim().isEmpty || _meaningCtrl.text.trim().isEmpty) return;
                    setState(() {
                      _words.insert(0, {'w': _wordCtrl.text.trim(), 'm': _meaningCtrl.text.trim()});
                      _wordCtrl.clear();
                      _meaningCtrl.clear();
                    });
                    _save();
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _words.isEmpty
                  ? const Center(child: Text('لا توجد كلمات مضافة بعد — أضف أول كلمة لتبدأ الحفظ.'))
                  : ListView.builder(
                      itemCount: _words.length,
                      itemBuilder: (_, i) => Card(
                        child: ListTile(
                          title: Text(_words[i]['w']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(_words[i]['m']!),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () {
                              setState(() => _words.removeAt(i));
                              _save();
                            },
                          ),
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

class _CoverAndRecallScreen extends StatefulWidget {
  const _CoverAndRecallScreen();

  @override
  State<_CoverAndRecallScreen> createState() => _CoverAndRecallScreenState();
}

class _CoverAndRecallScreenState extends State<_CoverAndRecallScreen> {
  final _titleCtrl = TextEditingController();
  final _defCtrl = TextEditingController();
  final List<Map<String, dynamic>> _cards = [
    {'q': 'قانون نيوتن الثاني (بالرموز العربية)', 'a': 'ق = ك × جـ (القوة تساوي الكتلة في العجلة)', 'shown': false},
    {'q': 'قانون السرعة المتوسطة', 'a': 'ع = ف ÷ ز (المسافة المقطوعة على الزمن)', 'shown': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('غطِّ وتذكّر')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.purple.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
            child: const Text('القراءة تخدعك — الاسترجاع يكشفك: حاول تذكّر التعريف أو القانون قبل الضغط لكشف الإجابة.', style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _titleCtrl, decoration: const InputDecoration(hintText: 'عنوان القانون/التعريف', isDense: true, border: OutlineInputBorder()))),
              const SizedBox(width: 6),
              Expanded(child: TextField(controller: _defCtrl, decoration: const InputDecoration(hintText: 'النص المخفي', isDense: true, border: OutlineInputBorder()))),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: () {
                  if (_titleCtrl.text.trim().isEmpty || _defCtrl.text.trim().isEmpty) return;
                  setState(() {
                    _cards.insert(0, {'q': _titleCtrl.text.trim(), 'a': _defCtrl.text.trim(), 'shown': false});
                    _titleCtrl.clear();
                    _defCtrl.clear();
                  });
                },
                child: const Text('إضافة'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ..._cards.map((c) {
            final shown = c['shown'] == true;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(c['q'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: shown ? Colors.green.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(shown ? c['a'].toString() : 'اضغط لكشف الإجابة بعد أن تتذكّرها'),
                  ),
                ),
                onTap: () => setState(() => c['shown'] = !shown),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SpacedRecallScreen extends StatelessWidget {
  const _SpacedRecallScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تثبيت المعلومة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('«تبدو مألوفة» لا يعني أنك تعرفها', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('هنا تسترجع الإجابة من ذهنك أولاً ثم نتحقق من ثقتك («هل أنت متأكد؟»)، وما تخطئ فيه مع الثقة يعود لك أولاً في اليوم التالي.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.library_books_rounded, color: DarbTheme.primaryBlue),
              title: const Text('اجلب أسئلة من بنوك مكتبتك', style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamScreen())),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayReviewScreen extends StatelessWidget {
  const _TodayReviewScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مراجعة اليوم')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: LocalDb.getMistakes(),
        builder: (context, snap) {
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.celebration_rounded, size: 64, color: Colors.amber),
                    const SizedBox(height: 12),
                    const Text('لا توجد مراجعات مستحقة اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('كل البطاقات والأخطاء التي تحفظها تُجدول هنا تلقائياً لتثبت في ذاكرتك.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 18),
                    FilledButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
                  ],
                ),
              ),
            );
          }
          return MistakeBankScreen();
        },
      ),
    );
  }
}

class _CommonTrapsScreen extends StatefulWidget {
  const _CommonTrapsScreen();

  @override
  State<_CommonTrapsScreen> createState() => _CommonTrapsScreenState();
}

class _CommonTrapsScreenState extends State<_CommonTrapsScreen> {
  String _selectedSubject = 'التربية الإسلامية';
  static const _traps = {
    'التربية الإسلامية': [
      {'trap': 'الخلط بين شروط وجوب الحج وشروط صحته', 'fix': 'الوجوب: الإسلام، البلوغ، العقل، الاستطاعة. الصحة: الإسلام، العقل، الوقت، المكان.'},
      {'trap': 'نسيان نصيب الأم عند وجود فرع وارث', 'fix': 'تأخذ السدس فرضاً (1/6) مع الفرع الوارث، والثلث (1/3) عند عدمه وعدم تعدد الإخوة.'},
    ],
    'الفيزياء': [
      {'trap': 'التعويض بالسرعة الزاوية بالدرجات بدل الراديان', 'fix': 'في الحركة الدائرية يجب تحويل السرعة الزاوية دائماً إلى راديان/ثانية.'},
      {'trap': 'إغفال تحويل الكتلة إلى كيلوغرام والمسافة إلى متر', 'fix': 'راجع الوحدات الأساسية (كغ، م، ث) قبل التعويض في القانون.'},
    ],
    'اللغة العربية': [
      {'trap': 'إعراب الفعل الماضي بالضمة', 'fix': 'الفعل الماضي مبني دائماً (على الفتح، أو الضم مع واو الجماعة، أو السكون مع ضمائر الرفع المتحركة).'},
    ],
  };

  @override
  Widget build(BuildContext context) {
    final items = _traps[_selectedSubject] ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('بنك الأخطاء الشائعة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedSubject,
            decoration: const InputDecoration(labelText: 'اختر المادة', border: OutlineInputBorder()),
            items: _traps.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedSubject = v);
            },
          ),
          const SizedBox(height: 14),
          ...items.map((it) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الخطأ الشائع: ${it['trap']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                      const SizedBox(height: 6),
                      Text('الصواب وكيف تتفاداه: ${it['fix']}', style: const TextStyle(height: 1.5)),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class ExamCountdownHubScreen extends StatelessWidget {
  final DateTime examTarget;
  final String trackName;
  const ExamCountdownHubScreen({super.key, required this.examTarget, required this.trackName});

  @override
  Widget build(BuildContext context) {
    final diff = examTarget.difference(DateTime.now());
    final days = diff.isNegative ? 0 : diff.inDays;
    final weeks = days ~/ 7;

    return Scaffold(
      appBar: AppBar(title: const Text('موعد امتحانك وخطة الاستعداد')),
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
                Text(trackName, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('$days يوماً', style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
                Text('حوالي $weeks أسبوعاً متبقياً حتى امتحانات الشهادة السودانية', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MistakeBankScreen extends StatefulWidget {
  const MistakeBankScreen({super.key});

  @override
  State<MistakeBankScreen> createState() => _MistakeBankScreenState();
}

class _MistakeBankScreenState extends State<MistakeBankScreen> {
  List<Map<String, dynamic>> _mistakes = [];
  bool _loading = true;
  final Map<String, int> _mastery = {};
  final Map<String, String> _aiExplanations = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await LocalDb.getMistakes();
    final p = await SharedPreferences.getInstance();
    for (final item in m) {
      final qid = item['question_id'].toString();
      _mastery[qid] = p.getInt('mastery_$qid') ?? 0;
    }
    if (mounted) setState(() { _mistakes = m; _loading = false; });
  }

  Future<void> _explainMistake(Map<String, dynamic> m) async {
    final qid = m['question_id'].toString();
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سجّل الدخول لاستخدام شرح الأستاذ الذكي')));
      return;
    }
    setState(() => _aiExplanations[qid] = 'جاري تحليل الخطأ من منهج المادة...');
    try {
      final res = await http.post(
        Uri.parse('https://darb-app-five.vercel.app/api/ai'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({
          'mode': 'explain_mistake',
          'subject': m['subject_name'].toString(),
          'prompt': 'السؤال: ${m['question_text']}\nالخيارات: ${m['options']}',
        }),
      );
      final data = jsonDecode(res.body);
      if (mounted) {
        setState(() => _aiExplanations[qid] = data['reply']?.toString() ?? data['error']?.toString() ?? '');
      }
    } catch (_) {
      if (mounted) setState(() => _aiExplanations[qid] = 'تعذر الاتصال بالخادم.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دفتر أخطائي')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('أخطاؤك أثمن ما تراجع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text('أي سؤال تخطئ فيه في الامتحانات يُسجل هنا تلقائياً، ويعود لك حتى تجيبه صحيحاً 3 مرات فيُعدّ متقناً.'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('سلّم الإتقان', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _stepChip('صح 1', true),
                    const SizedBox(width: 6),
                    _stepChip('صح 2', false),
                    const SizedBox(width: 6),
                    _stepChip('صح 3', false),
                    const SizedBox(width: 6),
                    _stepChip('🏆 مُتقن', false),
                  ],
                ),
                const SizedBox(height: 14),
                if (_mistakes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text('لا توجد أخطاء مسجلة بعد! حل الأسئلة والامتحانات وسيتم حفظ أخطائك هنا تلقائياً.', textAlign: TextAlign.center),
                  )
                else ...[
                  ..._mistakes.map((m) {
                    final qid = m['question_id'].toString();
                    final lvl = _mastery[qid] ?? 0;
                    final exp = _aiExplanations[qid];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m['question_text'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('المادة: ${m['subject_name']} • الإتقان: $lvl / 3', style: const TextStyle(fontSize: 12, color: DarbTheme.primaryBlue)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _explainMistake(m),
                                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                                  label: const Text('اشرح الخطأ من الكتاب', style: TextStyle(fontSize: 12)),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green),
                                  onPressed: () async {
                                    await LocalDb.removeMistake(qid);
                                    _load();
                                  },
                                ),
                              ],
                            ),
                            if (exp != null) ...[
                              const Divider(),
                              FormattedAiView(content: exp, showCopyButton: false, fontSize: 13.5),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamScreen())),
                  icon: const Icon(Icons.quiz_rounded),
                  label: const Text('ابدأ حل أسئلة'),
                ),
              ],
            ),
    );
  }

  Widget _stepChip(String label, bool active) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? Colors.amber.withValues(alpha: 0.25) : Colors.grey.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class QuizChallengeScreen extends StatefulWidget {
  const QuizChallengeScreen({super.key});

  @override
  State<QuizChallengeScreen> createState() => _QuizChallengeScreenState();
}

class _QuizChallengeScreenState extends State<QuizChallengeScreen> {
  final _codeCtrl = TextEditingController();
  String? _generatedCode;

  void _createChallenge() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    setState(() => _generatedCode = List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحدّي 1 ضد 1')),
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
                const Text('تحدّ أصدقاءك في الشهادة السودانية!', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: DarbTheme.deepBlue),
                  onPressed: _createChallenge,
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('إنشاء كود تحدّي جديد'),
                ),
                if (_generatedCode != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text('كود التحدي: $_generatedCode', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, color: Colors.white),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _generatedCode!));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ كود التحدي')));
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(controller: _codeCtrl, decoration: const InputDecoration(hintText: 'أدخل كود التحدي', isDense: true, border: OutlineInputBorder())),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamScreen())), child: const Text('ابدأ')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
