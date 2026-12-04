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
          .select('id, name_ar')
          .eq('is_published', true)
          .order('sort_order');
      if (mounted) {
        setState(() {
          _subjects = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_subjects.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('أضف مادة وأسئلة من لوحة الإدارة لتظهر الاختبارات هنا.', textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _subjects.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final s = _subjects[i];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: DarbTheme.lightBlue,
              child: Icon(Icons.quiz_outlined, color: DarbTheme.primaryBlue),
            ),
            title: Text('اختبار: ${s['name_ar']}', style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.deepBlue)),
            subtitle: const Text('تصحيح خادمي آمن مع حفظ النتائج'),
            trailing: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QuizRunnerScreen(
                    subjectId: s['id'].toString(),
                    subjectName: s['name_ar'] ?? '',
                  ),
                ),
              ),
              child: const Text('بدء'),
            ),
          ),
        );
      },
    );
  }
}

class QuizRunnerScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const QuizRunnerScreen({super.key, required this.subjectId, required this.subjectName});

  @override
  State<QuizRunnerScreen> createState() => _QuizRunnerScreenState();
}

class _QuizRunnerScreenState extends State<QuizRunnerScreen> {
  List<Map<String, dynamic>> _questions = [];
  final Map<String, String> _selected = {};
  Map<String, dynamic>? _gradingResult;
  bool _loading = true;
  bool _submitting = false;
  int _secondsLeft = 300;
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
      final data = await Supabase.instance.client
          .from('questions')
          .select('id, stem_ar, question_options(id, label, option_text_ar, sort_order)')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true);
      if (mounted) {
        setState(() {
          _questions = List<Map<String, dynamic>>.from(data);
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
      if (mounted) {
        setState(() {
          _gradingResult = Map<String, dynamic>.from(res as Map);
          _submitting = false;
        });
      }
    } catch (_) {
      await LocalDb.enqueueSyncEvent(
        uuid: eventUuid,
        eventType: 'practice_quiz',
        payload: {'p_subject_id': widget.subjectId, 'p_answers': answersPayload},
      );
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('انقطع الاتصال: حُفظت إجاباتك في طابور المزامنة لترفع لاحقاً.')),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text('اختبار ${widget.subjectName}'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('$mins:$secs', style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
              ? const Center(child: Text('لا توجد أسئلة منشورة لهذه المادة بعد.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_gradingResult != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: DarbTheme.lightBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'النتيجة المؤكدة من الخادم: ${_gradingResult!['score']} من ${_gradingResult!['total']}',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: DarbTheme.deepBlue),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ..._questions.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final q = entry.value;
                      final qid = q['id'].toString();
                      final opts = List<Map<String, dynamic>>.from(q['question_options'] ?? [])
                        ..sort((a, b) => (a['sort_order'] ?? 0).compareTo(b['sort_order'] ?? 0));

                      Map<String, dynamic>? qRes;
                      if (_gradingResult != null) {
                        final list = List<Map<String, dynamic>>.from(_gradingResult!['results'] ?? []);
                        qRes = list.cast<Map<String, dynamic>?>().firstWhere((r) => r?['question_id'] == qid, orElse: () => null);
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${idx + 1}. ${q['stem_ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const SizedBox(height: 8),
                              ...opts.map((o) {
                                final oid = o['id'].toString();
                                return RadioListTile<String>(
                                  value: oid,
                                  groupValue: _selected[qid],
                                  title: Text('${o['label']}. ${o['option_text_ar'] ?? ''}'),
                                  onChanged: _gradingResult != null ? null : (v) => setState(() => _selected[qid] = v!),
                                );
                              }),
                              if (qRes != null) ...[
                                const Divider(),
                                Text(
                                  qRes['is_correct'] == true ? 'إجابة صحيحة' : 'إجابة غير صحيحة',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: qRes['is_correct'] == true ? Colors.green : Colors.red,
                                  ),
                                ),
                                if ((qRes['explanation_ar'] ?? '').toString().isNotEmpty)
                                  Text('التفسير: ${qRes['explanation_ar']}', style: const TextStyle(fontSize: 13)),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                    if (_gradingResult == null)
                      FilledButton(
                        onPressed: _submitting ? null : _submitQuiz,
                        style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: _submitting
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('تسليم وتصحيح الامتحان'),
                      ),
                  ],
                ),
    );
  }
}
