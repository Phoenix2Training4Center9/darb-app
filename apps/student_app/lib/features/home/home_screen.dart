import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';
import '../ai_tutor/ai_tutor_screen.dart';
import '../exams/exam_screen.dart';
import '../flashcards/flashcards_screen.dart';
import '../planner/study_schedule_screen.dart';
import '../tools/study_tools_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleLocale;
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const HomeScreen({
    super.key,
    required this.onToggleLocale,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  String _studentName = 'طالب دَرْب';
  String _studentEmail = '';
  String _trackName = 'الشهادة السودانية';
  String? _trackId;
  DateTime _examTarget = DateTime(2027, 4, 24, 14, 0);
  Duration _remaining = Duration.zero;
  Timer? _countdownTimer;

  int _solvedExamsCount = 0;
  int _studyMinutesToday = 0;
  List<Map<String, dynamic>> _tracks = [];
  List<Map<String, dynamic>> _cachedLessons = [];
  List<Map<String, dynamic>> _pendingSync = [];
  List<Map<String, dynamic>> _tasks = [];
  final _taskCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
    _loadProfile();
    _loadTracks();
    _loadTasks();
    _loadStats();
    _loadOffline();
    _loadStudyMinutes();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _taskCtrl.dispose();
    super.dispose();
  }

  void _updateRemaining() {
    final diff = _examTarget.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  Future<void> _loadStudyMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _studyMinutesToday = prefs.getInt('study_minutes_today') ?? 0);
    }
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    _studentEmail = user.email ?? '';
    try {
      final prof = await Supabase.instance.client
          .from('profiles')
          .select('full_name, academic_track_id, academic_tracks(name_ar, exam_date)')
          .eq('id', user.id)
          .maybeSingle();
      if (prof != null && mounted) {
        final track = prof['academic_tracks'] as Map<String, dynamic>?;
        DateTime target = DateTime(2027, 4, 24, 14, 0);
        if (track != null && track['exam_date'] != null) {
          final dt = DateTime.tryParse(track['exam_date'].toString());
          if (dt != null) target = DateTime(dt.year, dt.month, dt.day, 14, 0);
        }
        setState(() {
          _studentName = prof['full_name'] ?? user.email ?? 'طالب دَرْب';
          _trackId = prof['academic_track_id']?.toString();
          _trackName = track?['name_ar'] ?? 'الشهادة السودانية';
          _examTarget = target;
        });
        _updateRemaining();
      }
    } catch (_) {}
  }

  Future<void> _loadTracks() async {
    try {
      final data = await Supabase.instance.client
          .from('academic_tracks')
          .select('id, name_ar, exam_date')
          .eq('is_active', true)
          .order('grade_level');
      if (mounted) setState(() => _tracks = List<Map<String, dynamic>>.from(data));
    } catch (_) {}
  }

  Future<void> _changeTrack(String newTrackId) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await Supabase.instance.client.from('profiles').update({'academic_track_id': newTrackId}).eq('id', uid);
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث المساق الدراسي')));
      }
    } catch (_) {}
  }

  Future<void> _loadStats() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final res = await Supabase.instance.client
          .from('sync_events')
          .select('id')
          .eq('student_id', uid)
          .eq('event_type', 'practice_quiz');
      if (mounted) setState(() => _solvedExamsCount = (res as List).length);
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
    await _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت محاولة مزامنة الأحداث المعلقة')));
    }
  }

  void _openSchedule() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StudyScheduleScreen()));
  }

  void _openAccountDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حسابي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الاسم: $_studentName', style: const TextStyle(fontWeight: FontWeight.bold)),
            if (_studentEmail.isNotEmpty) Text('البريد: $_studentEmail'),
            const SizedBox(height: 6),
            Text('المساق: $_trackName'),
            Text('الاختبارات المحلولة: $_solvedExamsCount'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  void _openPrivacyDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الخصوصية وإدارة الحساب'),
        content: const SingleChildScrollView(
          child: Text(
            'منصة دَرْب التعليمية تحافظ على خصوصية بيانات الطلاب ولا تشارك معلومات الاتصال الشخصية مع أي جهة أخرى.\n\n'
            '• يتم تشفير كافة الاتصالات وحماية إجابات الاختبارات على الخادم.\n'
            '• يمكنك طلب حذف حسابك وبياناتك بالكامل عبر التواصل مع الإدارة أو تسجيل الخروج في أي وقت.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await Supabase.instance.client.auth.signOut();
            },
            child: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
            ),
            accountName: Text(_studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            accountEmail: Text(_studentEmail.isNotEmpty ? _studentEmail : _trackName),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: DarbTheme.primaryBlue, size: 34),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined, color: DarbTheme.primaryBlue),
            title: const Text('حسابي'),
            subtitle: Text(_trackName),
            onTap: () {
              Navigator.pop(context);
              _openAccountDialog();
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined, color: DarbTheme.primaryBlue),
            title: const Text('خطتي وجدول المذاكرة'),
            onTap: () {
              Navigator.pop(context);
              _openSchedule();
            },
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined, color: DarbTheme.primaryBlue),
            title: const Text('مؤقت المذاكرة (بومودورو)'),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadStudyMinutes());
            },
          ),
          ListTile(
            leading: const Icon(Icons.balance, color: DarbTheme.primaryBlue),
            title: const Text('حاسبة المواريث'),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InheritanceCalculatorScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note, color: DarbTheme.primaryBlue),
            title: const Text('ملاحظاتي الذكية'),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartNotesScreen()));
            },
          ),
          const Divider(),
          SwitchListTile(
            secondary: Icon(widget.isDarkMode ? Icons.dark_mode : Icons.light_mode_outlined),
            title: const Text('الوضع الداكن'),
            value: widget.isDarkMode,
            onChanged: (_) => widget.onToggleTheme(),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('تبديل اللغة (عربي / EN)'),
            onTap: () {
              Navigator.pop(context);
              widget.onToggleLocale();
            },
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('الخصوصية وإدارة الحساب'),
            onTap: () {
              Navigator.pop(context);
              _openPrivacyDialog();
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await Supabase.instance.client.auth.signOut();
            },
          ),
        ],
      ),
    );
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
      drawer: _buildDrawer(),
      appBar: AppBar(
        title: const Text('دَرْب | DARB', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'تبديل الوضع الداكن',
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'خطتي',
            onPressed: _openSchedule,
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 0) {
            _loadStats();
            _loadStudyMinutes();
          }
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

  Widget _statBox(String label, String value, {VoidCallback? onTap}) {
    final isDark = widget.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isDark ? const BorderSide(color: Colors.white12) : BorderSide.none,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _countdownUnit(String value, String label, {bool highlighted = false}) {
    final isDark = widget.isDarkMode;
    final bg = highlighted
        ? DarbTheme.primaryBlue
        : (isDark ? DarbTheme.darkBg : DarbTheme.lightBlue);
    final fg = highlighted
        ? Colors.white
        : (isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue);
    final lblColor = highlighted ? Colors.white70 : Colors.grey;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fg)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: lblColor, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(String title, String sub, IconData icon, VoidCallback onTap) {
    final isDark = widget.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? DarbTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? Colors.white12 : DarbTheme.primaryBlue.withOpacity(0.14)),
          boxShadow: isDark
              ? null
              : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue, size: 22),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolCircle(String label, IconData icon, VoidCallback onTap) {
    final isDark = widget.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: isDark ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
              child: Icon(icon, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final completedTasks = _tasks.where((t) => t['is_completed'] == true).length;
    final days = _remaining.inDays.toString();
    final hours = (_remaining.inHours % 24).toString().padLeft(2, '0');
    final mins = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Welcome Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('مرحباً، $_studentName', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: DarbTheme.deepBlue,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: _openSchedule,
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('خطتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_tracks.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _tracks.any((t) => t['id'].toString() == _trackId) ? _trackId : null,
                      hint: Text(_trackName, style: const TextStyle(fontSize: 12, color: DarbTheme.deepBlue, fontWeight: FontWeight.bold)),
                      isDense: true,
                      dropdownColor: Colors.white,
                      items: _tracks.map((t) {
                        return DropdownMenuItem<String>(
                          value: t['id'].toString(),
                          child: Text(t['name_ar'] ?? '', style: const TextStyle(fontSize: 12, color: DarbTheme.deepBlue)),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) _changeTrack(v);
                      },
                    ),
                  ),
                )
              else
                Text(_trackName, style: const TextStyle(color: DarbTheme.lightBlue, fontSize: 13)),
              const SizedBox(height: 8),
              const Text('طريقك نحو فهم أفضل ونتائج أقوى', style: TextStyle(color: DarbTheme.lightBlue, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Live 4-box Exam Countdown Card
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: widget.isDarkMode ? const BorderSide(color: Colors.white12) : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: widget.isDarkMode ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.timer_outlined, size: 18, color: widget.isDarkMode ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                    ),
                    const SizedBox(width: 10),
                    const Text('العد التنازلي لامتحانات الشهادة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _countdownUnit(days, 'يوم', highlighted: true),
                    const SizedBox(width: 8),
                    _countdownUnit(hours, 'ساعة'),
                    const SizedBox(width: 8),
                    _countdownUnit(mins, 'دقيقة'),
                    const SizedBox(width: 8),
                    _countdownUnit(secs, 'ثانية'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 4 Clean Arabic Stats Row
        Row(
          children: [
            Expanded(child: _statBox('الاختبارات', '$_solvedExamsCount', onTap: () => setState(() => _tabIndex = 2))),
            const SizedBox(width: 8),
            Expanded(child: _statBox('المهام', '$completedTasks/${_tasks.length}')),
            const SizedBox(width: 8),
            Expanded(child: _statBox('المحفوظات', '${_cachedLessons.length}', onTap: () => setState(() => _tabIndex = 4))),
            const SizedBox(width: 8),
            Expanded(
              child: _statBox(
                'التركيز',
                '$_studyMinutesToday د',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadStudyMinutes()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 2x2 Main Sections Grid
        const Text('الأقسام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            _sectionCard('منهجي', 'المواد والدروس والملخصات', Icons.menu_book_rounded, () => setState(() => _tabIndex = 1)),
            _sectionCard('الواجب والامتحانات', 'اختبر نفسك بزمن وتصحيح', Icons.quiz_rounded, () => setState(() => _tabIndex = 2)),
            _sectionCard('الحفظ والمراجعة', 'بطاقات التكرار المتباعد', Icons.style_rounded, () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('البطاقات التعليمية')),
                    body: const FlashcardsScreen(),
                  ),
                ),
              );
            }),
            _sectionCard('الشرح والفهم', 'اسأل المعلم الذكي عن أي درس', Icons.lightbulb_outline, () => setState(() => _tabIndex = 3)),
          ],
        ),
        const SizedBox(height: 14),

        // Study Tools Horizontal Row
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: widget.isDarkMode ? const BorderSide(color: Colors.white12) : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('أدوات المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _toolCircle(
                        'مؤقت المذاكرة',
                        Icons.timer_outlined,
                        () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadStudyMinutes()),
                      ),
                      const SizedBox(width: 10),
                      _toolCircle(
                        'حاسبة المواريث',
                        Icons.balance,
                        () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InheritanceCalculatorScreen())),
                      ),
                      const SizedBox(width: 10),
                      _toolCircle(
                        'ملاحظاتي',
                        Icons.edit_note,
                        () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartNotesScreen())),
                      ),
                      const SizedBox(width: 10),
                      _toolCircle('جدول المذاكرة', Icons.calendar_month_outlined, _openSchedule),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Daily Study Tasks Card
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: widget.isDarkMode ? const BorderSide(color: Colors.white12) : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('مهام النهاردة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Chip(
                      label: Text('$completedTasks / ${_tasks.length}', style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _taskCtrl,
                        decoration: const InputDecoration(hintText: 'أضف مهمة مذاكرة جديدة...', isDense: true, border: OutlineInputBorder()),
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
                          style: TextStyle(decoration: t['is_completed'] == true ? TextDecoration.lineThrough : null),
                        ),
                        onChanged: (_) => _toggleTask(t),
                      )),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Weekly Challenge Banner
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: widget.isDarkMode ? const BorderSide(color: Colors.white12) : BorderSide.none,
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: widget.isDarkMode ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
              child: Icon(Icons.emoji_events_outlined, color: widget.isDarkMode ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
            ),
            title: const Text('تحدي الأسبوع وإنجازاتك', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('اختبارات محلولة: $_solvedExamsCount • خطة حتى 2027/4/24'),
            trailing: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
              onPressed: _openSchedule,
              child: const Text('خطتي'),
            ),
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
