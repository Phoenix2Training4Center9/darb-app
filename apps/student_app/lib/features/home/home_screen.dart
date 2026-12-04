import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';
import '../ai_tutor/ai_tutor_screen.dart';
import '../exams/exam_screen.dart';
import '../flashcards/flashcards_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleLocale;
  const HomeScreen({super.key, required this.onToggleLocale});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  String _studentName = 'طالب دَرْب';
  String _trackName = 'حدد مساقك الدراسي';
  int? _daysToExam;
  List<Map<String, dynamic>> _cachedLessons = [];
  List<Map<String, dynamic>> _pendingSync = [];
  List<Map<String, dynamic>> _tasks = [];
  final _taskCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadTasks();
    _loadOffline();
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final prof = await Supabase.instance.client
          .from('profiles')
          .select('full_name, academic_tracks(name_ar, exam_date)')
          .eq('id', user.id)
          .maybeSingle();
      if (prof != null && mounted) {
        final track = prof['academic_tracks'] as Map<String, dynamic>?;
        int? days;
        if (track != null && track['exam_date'] != null) {
          final dt = DateTime.tryParse(track['exam_date'].toString());
          if (dt != null) days = dt.difference(DateTime.now()).inDays;
        }
        setState(() {
          _studentName = prof['full_name'] ?? user.email ?? 'طالب دَرْب';
          _trackName = track?['name_ar'] ?? 'الشهادة السودانية';
          _daysToExam = days;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadTasks() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final data = await Supabase.instance.client
          .from('study_tasks')
          .select('id, title, is_completed')
          .eq('student_id', uid)
          .order('created_at', ascending: false);
      if (mounted) setState(() => _tasks = List<Map<String, dynamic>>.from(data));
    } catch (_) {}
  }

  Future<void> _addTask() async {
    final title = _taskCtrl.text.trim();
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (title.isEmpty || uid == null) return;
    _taskCtrl.clear();
    try {
      await Supabase.instance.client.from('study_tasks').insert({'student_id': uid, 'title': title});
      _loadTasks();
    } catch (_) {}
  }

  Future<void> _toggleTask(Map<String, dynamic> t) async {
    final next = !(t['is_completed'] == true);
    try {
      await Supabase.instance.client.from('study_tasks').update({'is_completed': next}).eq('id', t['id']);
      _loadTasks();
    } catch (_) {}
  }

  Future<void> _loadOffline() async {
    final rows = await LocalDb.getCachedLessons();
    final syncs = await LocalDb.getPendingSyncEvents();
    if (mounted) {
      setState(() {
        _cachedLessons = rows;
        _pendingSync = syncs;
      });
    }
  }

  Future<void> _syncNow() async {
    for (final ev in _pendingSync) {
      try {
        final payload = jsonDecode(ev['payload'].toString()) as Map<String, dynamic>;
        await Supabase.instance.client.rpc('submit_practice_quiz', params: {
          'p_subject_id': payload['p_subject_id'],
          'p_client_event_uuid': ev['client_event_uuid'],
          'p_answers': payload['p_answers'],
        });
        await LocalDb.markSynced(ev['client_event_uuid'].toString());
      } catch (_) {}
    }
    await _loadOffline();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت محاولة مزامنة الأحداث المعلقة')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      const AcademyScreen(),
      const ExamScreen(),
      const AiTutorScreen(),
      _buildOfflinePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('دَرْب | DARB', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.language), onPressed: widget.onToggleLocale),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => Supabase.instance.client.auth.signOut()),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 4) _loadOffline();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'الأكاديمية'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), label: 'الاختبارات'),
          NavigationDestination(icon: Icon(Icons.smart_toy_outlined), label: 'المساعد'),
          NavigationDestination(icon: Icon(Icons.offline_pin_outlined), label: 'المحفوظات'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('مرحباً، $_studentName', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(_trackName, style: const TextStyle(color: DarbTheme.lightBlue, fontSize: 13)),
              if (_daysToExam != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(999)),
                  child: Text('المتبقي للامتحان: $_daysToExam يوماً', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('مهام المذاكرة اليومية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.deepBlue)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _taskCtrl,
                        decoration: const InputDecoration(hintText: 'أضف مهمة مذاكرة...', isDense: true, border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                      onPressed: _addTask,
                      child: const Text('إضافة'),
                    ),
                  ],
                ),
                if (_tasks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ..._tasks.take(5).map((t) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: t['is_completed'] == true,
                        title: Text(
                          t['title'] ?? '',
                          style: TextStyle(
                            decoration: t['is_completed'] == true ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        onChanged: (_) => _toggleTask(t),
                      )),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.style_outlined, color: DarbTheme.primaryBlue),
                  title: const Text('البطاقات'),
                  subtitle: const Text('مراجعة متباعدة'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('البطاقات التعليمية')),
                        body: const FlashcardsScreen(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.smart_toy_outlined, color: DarbTheme.primaryBlue),
                  title: const Text('المدرس الذكي'),
                  subtitle: const Text('شرح وتلخيص'),
                  onTap: () => setState(() => _tabIndex = 3),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOfflinePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_pendingSync.isNotEmpty)
          Card(
            color: DarbTheme.lightBlue,
            child: ListTile(
              title: Text('يوجد ${_pendingSync.length} نتيجة بانتظار المزامنة'),
              trailing: FilledButton(
                onPressed: _syncNow,
                style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                child: const Text('مزامنة الآن'),
              ),
            ),
          ),
        if (_cachedLessons.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('لا توجد دروس محفوظة دون إنترنت حتى الآن.')),
          )
        else
          ..._cachedLessons.map((item) => Card(
                child: ListTile(
                  title: Text(item['title_ar'] ?? ''),
                  subtitle: Text(item['subject_name'] ?? ''),
                  trailing: const Icon(Icons.check_circle, color: Colors.green),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LessonReaderScreen(
                        lessonId: item['id'].toString(),
                        subjectName: item['subject_name'] ?? '',
                        title: item['title_ar'] ?? '',
                        content: item['content_md'] ?? '',
                        summary: item['summary_md'] ?? '',
                      ),
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}
