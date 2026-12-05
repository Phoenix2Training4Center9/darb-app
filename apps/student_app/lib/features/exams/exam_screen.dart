import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  List<Map<String, dynamic>> _subjects = [];
  String _selectedTrack = 'grade-12-scientific';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    try {
      final data = await Supabase.instance.client
          .from('subjects')
          .select('id, name_ar, sort_order, academic_tracks(slug, name_ar)')
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      if (mounted) {
        setState(() {
          _subjects = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
      }
    } catch (_) {
      final cached = await LocalDb.getCachedMcqs(widget.subjectId);
      if (cached.isNotEmpty && mounted) {
        final mapped = cached.map((q) => {
              'id': q['id'],
              'stem_ar': q['question_text'],
              'difficulty': q['difficulty'],
              'question_options': q['options'],
            }).toList();
        setState(() {
          _questions = mapped.take(widget.questionLimit).toList();
          _secondsLeft = (_questions.length * 45).clamp(300, 7200);
          _loading = false;
        });
        return;
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _bySlug(String slug) {
    return _subjects.where((s) {
      final tr = s['academic_tracks'] as Map<String, dynamic>?;
      return tr?['slug'] == slug;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_loading) return const Center(child: CircularProgressIndicator());

    final core = _bySlug('grade-12-core');
    final trackSubjects = _bySlug(_selectedTrack);
    final trackTitle = _selectedTrack == 'grade-12-scientific' ? 'مواد المساق العلمي' : 'مواد المساق الأدبي';

    return RefreshIndicator(
      onRefresh: _loadSubjects,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'grade-12-scientific', icon: Icon(Icons.science_outlined), label: Text('المساق العلمي')),
              ButtonSegment(value: 'grade-12-literary', icon: Icon(Icons.history_edu_outlined), label: Text('المساق الأدبي')),
            ],
            selected: {_selectedTrack},
            onSelectionChanged: (s) => setState(() => _selectedTrack = s.first),
          ),
          const SizedBox(height: 16),
          Text('المواد المشتركة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : DarbTheme.deepBlue)),
          const SizedBox(height: 8),
          ...core.map((s) => _subjectTile(s, isDark)),
          const SizedBox(height: 16),
          Text(trackTitle, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : DarbTheme.deepBlue)),
          const SizedBox(height: 8),
          if (trackSubjects.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد مواد منشورة في هذا المساق بعد.')))
          else
            ...trackSubjects.map((s) => _subjectTile(s, isDark)),
        ],
      ),
    );
  }

  Widget _subjectTile(Map<String, dynamic> s, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : DarbTheme.lightBlue,
          child: Icon(Icons.quiz_outlined, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
        ),
        title: Text(s['name_ar'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('اختبارات الأبواب + الاختبار الشامل للكتاب'),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: DarbTheme.primaryBlue),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SubjectExamsScreen(
              subjectId: s['id'].toString(),
              subjectName: s['name_ar'] ?? '',
            ),
          ),
        ),
      ),
    );
  }
}

class SubjectExamsScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const SubjectExamsScreen({super.key, required this.subjectId, required this.subjectName});

  @override
  State<SubjectExamsScreen> createState() => _SubjectExamsScreenState();
}

class _SubjectExamsScreenState extends State<SubjectExamsScreen> {
  List<Map<String, dynamic>> _units = [];
  String _difficulty = 'all';
  int _unitCount = 40;
  int _bookCount = 200;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    try {
      final data = await Supabase.instance.client
          .from('units')
          .select('id, title_ar, sort_order')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startQuiz({String? unitId, required String title, required int limit}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizRunnerScreen(
          subjectId: widget.subjectId,
          subjectName: title,
          unitId: unitId,
          difficulty: _difficulty,
          questionLimit: limit,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text('اختبارات ${widget.subjectName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('1. اختر مستوى الامتحان:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(label: const Text('شامل (3 مستويات)'), selected: _difficulty == 'all', onSelected: (_) => setState(() => _difficulty = 'all')),
                            ChoiceChip(label: const Text('مستوى 1: أساسي'), selected: _difficulty == 'easy', onSelected: (_) => setState(() => _difficulty = 'easy')),
                            ChoiceChip(label: const Text('مستوى 2: متوسط'), selected: _difficulty == 'medium', onSelected: (_) => setState(() => _difficulty = 'medium')),
                            ChoiceChip(label: const Text('مستوى 3: متقدم'), selected: _difficulty == 'hard', onSelected: (_) => setState(() => _difficulty = 'hard')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('2. عدد أسئلة اختبار الباب: $_unitCount سؤال', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Slider(
                          value: _unitCount.toDouble(),
                          min: 40,
                          max: 150,
                          divisions: 11,
                          label: '$_unitCount سؤال',
                          onChanged: (v) => setState(() => _unitCount = v.round()),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('اختبارات الأبواب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : DarbTheme.deepBlue)),
                const SizedBox(height: 8),
                if (_units.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد أبواب منشورة لهذه المادة بعد.')))
                else
                  ..._units.map((u) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : DarbTheme.lightBlue,
                            child: Text('${u['sort_order'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          title: Text('اختبار ${u['title_ar']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('حتى $_unitCount سؤال بدون تكرار'),
                          trailing: FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                            onPressed: () => _startQuiz(
                              unitId: u['id'].toString(),
                              title: '${widget.subjectName} — ${u['title_ar']}',
                              limit: _unitCount,
                            ),
                            child: const Text('ابدأ'),
                          ),
                        ),
                      )),
                const SizedBox(height: 14),
                Card(
                  color: isDark ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('الاختبار الشامل لكل الكتاب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('عدد الأسئلة: $_bookCount سؤال بدون تكرار (من 200 إلى 400)'),
                        Slider(
                          value: _bookCount.toDouble(),
                          min: 200,
                          max: 400,
                          divisions: 4,
                          label: '$_bookCount سؤال',
                          onChanged: (v) => setState(() => _bookCount = v.round()),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 12)),
                            onPressed: () => _startQuiz(
                              unitId: null,
                              title: 'الاختبار الشامل — ${widget.subjectName}',
                              limit: _bookCount,
                            ),
                            icon: const Icon(Icons.assignment_turned_in),
                            label: const Text('بدء الاختبار الشامل للكتاب'),
                          ),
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

class QuizRunnerScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final String? unitId;
  final String difficulty;
  final int questionLimit;

  const QuizRunnerScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
    this.unitId,
    this.difficulty = 'all',
    this.questionLimit = 40,
  });

  @override
  State<QuizRunnerScreen> createState() => _QuizRunnerScreenState();
}

class _QuizRunnerScreenState extends State<QuizRunnerScreen> {
  List<Map<String, dynamic>> _questions = [];
  final Map<String, String> _selected = {};
  Map<String, dynamic>? _gradingResult;
  bool _loading = true;
  bool _submitting = false;
  int _secondsLeft = 600;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      var query = Supabase.instance.client
          .from('questions')
          .select('id, stem_ar, difficulty, question_options(id, label, option_text_ar, sort_order)')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true);

      if (widget.unitId != null) {
        query = query.eq('unit_id', widget.unitId!);
      }
      if (widget.difficulty != 'all') {
        query = query.eq('difficulty', widget.difficulty);
      }

      final data = await query;
      final list = List<Map<String, dynamic>>.from(data)..shuffle();
      final taken = list.take(widget.questionLimit).toList();
      await LocalDb.saveMcqsOffline(widget.subjectId, taken.map((q) => {
            'id': q['id'],
            'question_text': q['stem_ar'],
            'options': q['question_options'] ?? [],
            'difficulty': q['difficulty'] ?? 'medium',
          }).toList());

      if (mounted) {
        setState(() {
          _questions = taken;
          _secondsLeft = (_questions.length * 45).clamp(300, 7200);
          _loading = false;
        });
        if (_questions.isNotEmpty) {
          _timer = Timer.periodic(const Duration(seconds: 1), (t) {
            if (_secondsLeft <= 0) {
              t.cancel();
            } else if (mounted) {
              setState(() => _secondsLeft--);
            }
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitQuiz() async {
    _timer?.cancel();
    setState(() => _submitting = true);
    final eventUuid = const Uuid().v4();
    final answersPayload = _questions.map((q) {
      final qid = q['id'].toString();
      return {
        'question_id': qid,
        'selected_option_id': _selected[qid] ?? '',
      };
    }).toList();

    try {
      final res = await Supabase.instance.client.rpc('submit_practice_quiz', params: {
        'p_subject_id': widget.subjectId,
        'p_client_event_uuid': eventUuid,
        'p_answers': answersPayload,
      });
      final gRes = Map<String, dynamic>.from(res as Map);
      final details = (gRes['details'] as List?) ?? [];
      for (final d in details) {
        if (d is Map && d['is_correct'] == false) {
          final qid = d['question_id']?.toString() ?? '';
          final qMatch = _questions.firstWhere((q) => q['id'].toString() == qid, orElse: () => <String, dynamic>{});
          if (qMatch.isNotEmpty) {
            final opts = List<Map<String, dynamic>>.from(qMatch['question_options'] ?? []);
            final selId = _selected[qid] ?? '';
            final chosenIdx = opts.indexWhere((o) => o['id'].toString() == selId);
            await LocalDb.saveMistake(
              questionId: qid,
              subjectId: widget.subjectId,
              subjectName: widget.subjectName,
              questionText: qMatch['stem_ar']?.toString() ?? '',
              options: opts.map((o) => '${o['label']}. ${o['option_text_ar']}').toList(),
              chosenIndex: chosenIdx,
            );
          }
        }
      }
      setState(() {
        _gradingResult = gRes;
        _submitting = false;
      });
    } catch (_) {
      await LocalDb.enqueueSyncEvent(
        uuid: eventUuid,
        eventType: 'practice_quiz',
        payload: {'p_subject_id': widget.subjectId, 'p_answers': answersPayload},
      );
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أنت غير متصل: تم حفظ إجاباتك للمزامنة التلقائية لاحقاً')),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName),
        actions: [
          if (_gradingResult == null && _questions.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('$mm:$ss', style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
              ? const Center(child: Text('لا توجد أسئلة منشورة لهذا الاختيار بعد.'))
              : _gradingResult != null
                  ? _buildResultView()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _questions.length + 1,
                      itemBuilder: (context, i) {
                        if (i == _questions.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: DarbTheme.primaryBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: _submitting ? null : _submitQuiz,
                              child: _submitting
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : Text('تسليم الاختبار (${_questions.length} سؤال)', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          );
                        }
                        final q = _questions[i];
                        final qid = q['id'].toString();
                        final opts = List<Map<String, dynamic>>.from(q['question_options'] ?? []);
                        opts.sort((a, b) => (a['sort_order'] ?? 0).compareTo(b['sort_order'] ?? 0));

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('سؤال ${i + 1}: ${q['stem_ar']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 8),
                                ...opts.map((o) => RadioListTile<String>(
                                      dense: true,
                                      value: o['id'].toString(),
                                      groupValue: _selected[qid],
                                      title: Text('${o['label']}. ${o['option_text_ar']}'),
                                      onChanged: (v) {
                                        if (v != null) setState(() => _selected[qid] = v);
                                      },
                                    )),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }

  Widget _buildResultView() {
    final score = _gradingResult?['score'] ?? 0;
    final total = _gradingResult?['total'] ?? _questions.length;
    final pct = _gradingResult?['percentage'] ?? 0;
    final breakdown = List<Map<String, dynamic>>.from(_gradingResult?['breakdown'] ?? []);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: DarbTheme.deepBlue, borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              const Text('نتيجة الاختبار', style: TextStyle(color: DarbTheme.lightBlue)),
              const SizedBox(height: 6),
              Text('$score / $total ($pct%)', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...breakdown.map((b) {
          final ok = b['is_correct'] == true;
          return Card(
            child: ListTile(
              leading: Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? Colors.green : Colors.red),
              title: Text(ok ? 'إجابة صحيحة' : 'إجابة خاطئة'),
              subtitle: Text((b['explanation_ar'] ?? '').toString()),
            ),
          );
        }),
      ],
    );
  }
}
