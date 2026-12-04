import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';
import '../exams/exam_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadProfile();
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
      _buildOfflinePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('دَرْب | DARB', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.language), onPressed: widget.onToggleLocale),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Supabase.instance.client.auth.signOut(),
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 3) _loadOffline();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'الأكاديمية'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), label: 'الاختبارات'),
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
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.offline_pin, color: DarbTheme.primaryBlue),
                  title: Text('${_cachedLessons.length}'),
                  subtitle: const Text('دروس Offline'),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.sync, color: DarbTheme.primaryBlue),
                  title: Text('${_pendingSync.length}'),
                  subtitle: const Text('معلق للمزامنة'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.quiz_outlined, color: DarbTheme.primaryBlue),
            title: const Text('محاكي الامتحانات وبنك الأسئلة'),
            subtitle: const Text('اختبر مستواك بتصحيح فوري على الخادم'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => setState(() => _tabIndex = 2),
          ),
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
