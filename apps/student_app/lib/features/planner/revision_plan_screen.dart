import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';
import '../exams/exam_screen.dart';

class RevisionPlanScreen extends StatefulWidget {
  const RevisionPlanScreen({super.key});

  @override
  State<RevisionPlanScreen> createState() => _RevisionPlanScreenState();
}

class _RevisionPlanScreenState extends State<RevisionPlanScreen> {
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _mistakes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final subs = await Supabase.instance.client
          .from('subjects')
          .select('id, name_ar')
          .eq('is_active', true)
          .order('sort_order');
      final mistakes = await LocalDb.getMistakes();
      if (mounted) {
        setState(() {
          _subjects = List<Map<String, dynamic>>.from(subs);
          _mistakes = mistakes;
          _loading = false;
        });
      }
    } catch (_) {
      final mistakes = await LocalDb.getMistakes();
      if (mounted) setState(() { _mistakes = mistakes; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحفظ والمراجعة الذكية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('خطة المراجعة المتباعدة', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text(
                        'القاعدة الذهبية للتثبيت: راجع الدرس بعد 24 ساعة، ثم بعد 3 أيام، ثم بعد 7 أيام. اختر المادة أدناه لفتح دروسها أو بطاقاتها التعليمية.',
                        style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  color: Colors.red.withValues(alpha: 0.08),
                  child: ListTile(
                    leading: const Icon(Icons.error_outline_rounded, color: Colors.red, size: 30),
                    title: Text('بنك الأخطاء الذكي (${_mistakes.length} سؤالاً)', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('تدرّب على الأسئلة التي أخطأت فيها سابقاً'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MistakeBankScreen())).then((_) => _load()),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('مراجعة حسب المادة (الدروس والبطاقات)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                ..._subjects.map((s) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.menu_book_rounded)),
                        title: Text(s['name_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: const Text('اضغط لفتح مسار المادة والبطاقات الخاصة بها'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SubjectUnitsScreen(
                              subjectId: s['id'].toString(),
                              subjectName: s['name_ar'].toString(),
                            ),
                          ),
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
                const SizedBox(height: 10),
                Text('التاريخ المحدد: ${examTarget.year}/${examTarget.month}/${examTarget.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('خارطة الطريق للـ 30 يوماً الأخيرة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _phaseCard('المرحلة الأولى', 'إتمام فهم الوحدات المتبقية وتلخيص القوانين بالعربية', Icons.check_circle_outline_rounded),
          _phaseCard('المرحلة الثانية', 'حل الامتحانات الشاملة وبنك الأخطاء يومياً', Icons.quiz_rounded),
          _phaseCard('المرحلة الثالثة', 'المراجعة السريعة والراحة والنوم المبكر قبل الفجر', Icons.alarm_on_rounded),
        ],
      ),
    );
  }

  Widget _phaseCard(String title, String body, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: DarbTheme.primaryBlue, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(body),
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await LocalDb.getMistakes();
    if (mounted) setState(() { _mistakes = m; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بنك الأخطاء الذكي')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _mistakes.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('لا توجد أخطاء مسجلة بعد! أي سؤال تخطئ فيه أثناء الاختبارات سيُحفظ هنا تلقائياً لتراجعه وتتقنه.', textAlign: TextAlign.center),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => _MistakePracticeQuizScreen(mistakes: _mistakes))).then((_) => _load());
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text('امتحنّي في أخطائي فقط (${_mistakes.length})'),
                    ),
                    const SizedBox(height: 14),
                    ..._mistakes.map((m) {
                      final opts = (m['options'] as List?) ?? [];
                      final chosen = (m['chosen_index'] as int?) ?? -1;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(m['question_text'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('المادة: ${m['subject_name']}', style: const TextStyle(fontSize: 12, color: DarbTheme.primaryBlue)),
                                if (chosen >= 0 && chosen < opts.length)
                                  Text('إجابتك السابقة: ${opts[chosen]}', style: const TextStyle(fontSize: 12, color: Colors.red)),
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green),
                            tooltip: 'تم الفهم — إزالة',
                            onPressed: () async {
                              await LocalDb.removeMistake(m['question_id'].toString());
                              _load();
                            },
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }
}

class _MistakePracticeQuizScreen extends StatefulWidget {
  final List<Map<String, dynamic>> mistakes;
  const _MistakePracticeQuizScreen({required this.mistakes});

  @override
  State<_MistakePracticeQuizScreen> createState() => _MistakePracticeQuizScreenState();
}

class _MistakePracticeQuizScreenState extends State<_MistakePracticeQuizScreen> {
  final Map<String, int> _answers = {};
  bool _submitted = false;
  int _correct = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اختبار كراسة أخطائي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...widget.mistakes.asMap().entries.map((entry) {
            final i = entry.key;
            final q = entry.value;
            final qid = q['question_id'].toString();
            final opts = (q['options'] as List?) ?? [];
            final correctIdx = (q['correct_index'] as int?) ?? -1;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}. ${q['question_text']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...List.generate(opts.length, (oi) {
                      return RadioListTile<int>(
                        value: oi,
                        groupValue: _answers[qid],
                        title: Text(opts[oi].toString()),
                        onChanged: _submitted ? null : (v) => setState(() => _answers[qid] = v!),
                      );
                    }),
                    if (_submitted && correctIdx >= 0 && correctIdx < opts.length)
                      Text('الإجابة الصحيحة: ${opts[correctIdx]}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            );
          }),
          if (!_submitted)
            FilledButton(
              onPressed: () async {
                int c = 0;
                for (final q in widget.mistakes) {
                  final qid = q['question_id'].toString();
                  final ci = (q['correct_index'] as int?) ?? -1;
                  if (ci >= 0 && _answers[qid] == ci) {
                    c++;
                    await LocalDb.removeMistake(qid);
                  }
                }
                setState(() { _submitted = true; _correct = c; });
              },
              child: const Text('تصحيح وإزالة الأسئلة المتقنة'),
            )
          else
            Card(
              color: Colors.green.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('أحسنت! أتقنت $_correct من ${widget.mistakes.length} أسئلة.', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
        ],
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
  int _myBestScore = 0;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  Future<void> _loadBest() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _myBestScore = p.getInt('darb_challenge_best') ?? 0);
  }

  void _createChallenge() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    final code = List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
    setState(() => _generatedCode = code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحدّي 1 ضد 1 ولوحة المتصدرين')),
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
                const SizedBox(height: 6),
                Text('أعلى نتيجة حققتها: $_myBestScore / 10 نقاط', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: DarbTheme.deepBlue),
                  onPressed: _createChallenge,
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('إنشاء كود تحدّي جديد'),
                ),
                if (_generatedCode != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('كود التحدي: $_generatedCode', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, color: Colors.white),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: 'أتحداك في منصة دَرْب! أدخل الكود: $_generatedCode'));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ دعوة التحدي')));
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الانضمام لتحدي صديق', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(hintText: 'أدخل الكود (6 خانات)', isDense: true, border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamScreen()));
                        },
                        child: const Text('ابدأ التحدي'),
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
}
