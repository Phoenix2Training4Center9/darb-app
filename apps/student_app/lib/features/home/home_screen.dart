import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';
import '../ai_tutor/ai_tutor_screen.dart';
import '../exams/exam_screen.dart';
import '../planner/study_schedule_screen.dart';
import '../planner/daily_planner_screen.dart';
import '../planner/revision_plan_screen.dart';
import '../tools/better_version_screen.dart';
import '../tools/smart_alarm_screen.dart';
import '../tools/habits_and_ambassador_screen.dart';
import '../tools/academic_tools_screen.dart';
import '../tools/study_tools_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleLocale;
  final VoidCallback onToggleTheme;
  final bool isDarkMode;
  final VoidCallback? onExitGuest;

  const HomeScreen({
    super.key,
    required this.onToggleLocale,
    required this.onToggleTheme,
    required this.isDarkMode,
    this.onExitGuest,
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
  int _gardenTrees = 0;
  String _lastLessonTitle = '';
  String _lastLessonSubject = '';
  List<Map<String, dynamic>> _tracks = [];
  List<Map<String, dynamic>> _cachedLessons = [];
  List<Map<String, dynamic>> _pendingSync = [];
  List<Map<String, dynamic>> _tasks = [];
  final _taskCtrl = TextEditingController();
  Map<String, String> _appSettings = {'website_url': 'https://darb-app-five.vercel.app/home'};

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
    _loadLocalCounters();
    _loadAppSettings();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _taskCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAppSettings() async {
    try {
      final rows = await Supabase.instance.client.from('app_settings').select('key, value');
      final m = <String, String>{'website_url': 'https://darb-app-five.vercel.app/home'};
      for (final r in rows) {
        final v = (r['value'] ?? '').toString().trim();
        if (v.isNotEmpty) m[r['key'].toString()] = v;
      }
      if (mounted) setState(() => _appSettings = m);
    } catch (_) {}
  }

  void _openChannelsSheet() {
    final tg = _appSettings['telegram_url'] ?? '';
    final fb = _appSettings['facebook_url'] ?? '';
    final web = _appSettings['website_url'] ?? 'https://darb-app-five.vercel.app/home';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('قنوات منصة دَرْب الرسمية', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF0088CC), child: Icon(Icons.send_rounded, color: Colors.white)),
                title: const Text('قناة تيلجرام'),
                subtitle: Text(tg.isEmpty ? 'سيتم إضافة الرابط قريباً من الإدارة' : tg, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: tg.isEmpty ? null : () => launchUrl(Uri.parse(tg), mode: LaunchMode.externalApplication),
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF1877F2), child: Icon(Icons.facebook_rounded, color: Colors.white)),
                title: const Text('صفحة فيسبوك'),
                subtitle: Text(fb.isEmpty ? 'سيتم إضافة الرابط قريباً من الإدارة' : fb, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: fb.isEmpty ? null : () => launchUrl(Uri.parse(fb), mode: LaunchMode.externalApplication),
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: DarbTheme.primaryBlue, child: Icon(Icons.language_rounded, color: Colors.white)),
                title: const Text('الموقع الإلكتروني'),
                subtitle: Text(web, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => launchUrl(Uri.parse(web), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openWhatsApp() {
    final wa = (_appSettings['whatsapp_number'] ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (wa.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يتم إضافة رقم الواتساب بعد في لوحة الإدارة.')));
      return;
    }
    launchUrl(Uri.parse('https://wa.me/$wa'), mode: LaunchMode.externalApplication);
  }

  void _updateRemaining() {
    final diff = _examTarget.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  Future<void> _loadLocalCounters() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _studyMinutesToday = prefs.getInt('study_minutes_today') ?? 0;
        _gardenTrees = prefs.getInt('garden_trees_count') ?? 0;
        _lastLessonTitle = prefs.getString('last_lesson_title') ?? '';
        _lastLessonSubject = prefs.getString('last_lesson_subject') ?? '';
      });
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

  void _openGarden() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BetterVersionScreen())).then((_) => _loadLocalCounters());
  }

  void _openDailyPlanner() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyPlannerScreen())).then((_) => _loadLocalCounters());
  }

  void _openExamCountdown() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamCountdownHubScreen(examTarget: _examTarget, trackName: _trackName)));
  }

  void _openRevisionPlan() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RevisionPlanScreen()));
  }

  void _openSmartAlarm() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartAlarmScreen()));
  }

  void _openMistakeBank() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MistakeBankScreen()));
  }

  void _openQuizChallenge() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuizChallengeScreen()));
  }

  void _openTodayTasksSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('مخطط اليوم — مهام اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            const SizedBox(height: 10),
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
                  onPressed: () async {
                    await _addTask();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._tasks.take(6).map((t) => CheckboxListTile(
                  dense: true,
                  value: t['is_completed'] == true,
                  title: Text(t['title'] ?? ''),
                  onChanged: (_) async {
                    await _toggleTask(t);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                )),
          ],
        ),
      ),
    );
  }

  void _openAllPlanHub() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _AllPlanHubScreen(
          onOpenSchedule: _openSchedule,
          onOpenTasks: _openTodayTasksSheet,
          onOpenGarden: _openGarden,
          onOpenAi: () => setState(() => _tabIndex = 3),
        ),
      ),
    );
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
            Text('أشجار الحديقة: $_gardenTrees 🌳'),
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
            onTap: () { Navigator.pop(context); _openAccountDialog(); },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined, color: DarbTheme.primaryBlue),
            title: const Text('خطتي الكاملة'),
            onTap: () { Navigator.pop(context); _openAllPlanHub(); },
          ),
          ListTile(
            leading: const Icon(Icons.verified_rounded, color: DarbTheme.primaryBlue),
            title: const Text('سفير دَرْب', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('ادعُ أصدقاءك واكسب مزايا التميّز'),
            onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DarbAmbassadorScreen())); },
          ),
          ListTile(
            leading: const Icon(Icons.offline_pin_outlined, color: DarbTheme.primaryBlue),
            title: const Text('المحفوظات (بدون إنترنت)'),
            onTap: () {
              Navigator.pop(context);
              _loadOffline();
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('المحفوظات والمزامنة')), body: _buildOfflinePage())));
            },
          ),
          ListTile(
            leading: const Icon(Icons.track_changes_rounded, color: Colors.teal),
            title: const Text('عاداتي اليومية'),
            onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyHabitsScreen())); },
          ),
          ListTile(
            leading: const Icon(Icons.percent_rounded, color: DarbTheme.primaryBlue),
            title: const Text('حاسبة نسبة الشهادة'),
            onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PercentageCalculatorScreen())); },
          ),
          ListTile(
            leading: const Icon(Icons.park_outlined, color: Colors.green),
            title: const Text('نسخة أفضل (حديقتي وزادك)'),
            onTap: () { Navigator.pop(context); _openGarden(); },
          ),
          ListTile(
            leading: const Icon(Icons.calculate_outlined, color: DarbTheme.primaryBlue),
            title: const Text('الآلة الحاسبة العلمية'),
            onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScientificCalculatorScreen())); },
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined, color: DarbTheme.primaryBlue),
            title: const Text('أدوات PDF وسكنر الورق'),
            onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PdfAndScannerScreen())); },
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
            onTap: () { Navigator.pop(context); widget.onToggleLocale(); },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('سياسة الخصوصية'),
            onTap: () {
              Navigator.pop(context);
              launchUrl(Uri.parse('https://darb-app-five.vercel.app/privacy'), mode: LaunchMode.externalApplication);
            },
          ),
          ListTile(
            leading: const Icon(Icons.campaign_rounded, color: DarbTheme.primaryBlue),
            title: const Text('قناة المنصة (تيلجرام • فيسبوك • الموقع)'),
            onTap: () { Navigator.pop(context); _openChannelsSheet(); },
          ),
          ListTile(
            leading: const Icon(Icons.chat_rounded, color: Color(0xFF1B8A5A)),
            title: const Text('تواصل معنا (واتساب)'),
            onTap: () { Navigator.pop(context); _openWhatsApp(); },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent),
            title: const Text('حذف الحساب والبيانات', style: TextStyle(color: Colors.redAccent)),
            onTap: () { Navigator.pop(context); _openPrivacyDialog(); },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(Supabase.instance.client.auth.currentSession == null ? 'تسجيل الدخول بحساب' : 'تسجيل الخروج', style: const TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              if (Supabase.instance.client.auth.currentSession == null) {
                widget.onExitGuest?.call();
              } else {
                await Supabase.instance.client.auth.signOut();
              }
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
    ];

    final navItems = [
      {'icon': Icons.home_sharp, 'label': 'الرئيسية'},
      {'icon': Icons.menu_book_sharp, 'label': 'المنهج الدراسي'},
      {'icon': Icons.quiz_sharp, 'label': 'الاختبارات'},
      {'icon': Icons.psychology_sharp, 'label': 'أستاذك'},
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
            tooltip: 'موعد الامتحان',
            onPressed: _openExamCountdown,
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(key: ValueKey(_tabIndex), child: pages[_tabIndex.clamp(0, 3)]),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: widget.isDarkMode ? const Color(0xFF13263B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: widget.isDarkMode ? const Color(0xFF254160) : const Color(0xFFD9E7F4)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(navItems.length, (i) {
              final active = _tabIndex == i;
              final color = active ? DarbTheme.primaryBlue : (widget.isDarkMode ? Colors.white60 : const Color(0xFF6B8196));
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() => _tabIndex = i);
                    if (i == 0) {
                      _loadStats();
                      _loadLocalCounters();
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: active ? DarbTheme.primaryBlue.withValues(alpha: 0.14) : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(navItems[i]['icon'] as IconData, color: color, size: 22),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          navItems[i]['label'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: color),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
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
    final bg = highlighted ? DarbTheme.primaryBlue : (isDark ? DarbTheme.darkBg : DarbTheme.lightBlue);
    final fg = highlighted ? Colors.white : (isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue);
    final lblColor = highlighted ? Colors.white70 : Colors.grey;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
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
        width: 78,
        child: Column(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: isDark ? DarbTheme.primaryBlue.withOpacity(0.22) : DarbTheme.lightBlue,
              child: Icon(icon, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _planMiniBtn(String label, IconData icon, VoidCallback onTap) {
    final isDark = widget.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? DarbTheme.primaryBlue.withOpacity(0.2) : DarbTheme.lightBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
          ),
          const SizedBox(height: 5),
          Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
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
                    onPressed: _openDailyPlanner,
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('ابدأ اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                child: const Text('الشهادة السودانية', style: TextStyle(fontSize: 12, color: DarbTheme.deepBlue, fontWeight: FontWeight.bold)),
              ),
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
            Expanded(child: _statBox('المهام', '$completedTasks/${_tasks.length}', onTap: _openTodayTasksSheet)),
            const SizedBox(width: 8),
            Expanded(child: _statBox('المحفوظات', '${_cachedLessons.length}', onTap: () => setState(() => _tabIndex = 4))),
            const SizedBox(width: 8),
            Expanded(child: _statBox('التركيز', '$_studyMinutesToday د', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadLocalCounters()))),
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
            _sectionCard('الواجب والامتحانات', 'اختبارات الأبواب والكتاب', Icons.quiz_rounded, () => setState(() => _tabIndex = 2)),
            _sectionCard('الحفظ والمراجعة', 'بطاقات التكرار المتباعد', Icons.style_rounded, () {
              _openRevisionPlan();
            }),
            _sectionCard('الشرح والفهم', 'اسأل المعلم الذكي', Icons.lightbulb_outline, () => setState(() => _tabIndex = 3)),
          ],
        ),
        const SizedBox(height: 14),

        // Study Tools Horizontal Row (All 8 requested tools)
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
                      _toolCircle('مؤقت المذاكرة', Icons.park_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadLocalCounters())),
                      const SizedBox(width: 8),
                      _toolCircle('الترجمة الذكية', Icons.translate, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiTranslateScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('قاموس الكلمات', Icons.book_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DictionaryScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('الإعراب', Icons.spellcheck, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IrabScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('حاسبة المواريث', Icons.balance, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InheritanceCalculatorScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('الآلة الحاسبة', Icons.calculate_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScientificCalculatorScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('أدوات PDF', Icons.folder_copy_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PdfAndScannerScreen()))),
                      const SizedBox(width: 8),
                      _toolCircle('صور الورق PDF', Icons.document_scanner_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PdfAndScannerScreen(startInScanner: true)))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // "خطتي" Card (Replacing old مهام النهاردة)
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
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('خطتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('نظم يومك ووقتك', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 16), onPressed: _openAllPlanHub),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: _openTodayTasksSheet,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: widget.isDarkMode ? DarbTheme.primaryBlue.withOpacity(0.18) : DarbTheme.lightBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('مهام اليوم ($completedTasks/${_tasks.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const Text('+ ضيف', style: TextStyle(color: DarbTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: _openSchedule,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('موعد امتحانك', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.9,
                  children: [
                    _planMiniBtn('رفيق المذاكرة', Icons.sentiment_satisfied_alt, () => setState(() => _tabIndex = 3)),
                    _planMiniBtn('نسخة أفضل', Icons.spa_outlined, _openGarden),
                    _planMiniBtn('جدول مذاكرة', Icons.calendar_today, _openSchedule),
                    _planMiniBtn('مخطط اليوم', Icons.edit_calendar, _openDailyPlanner),
                    _planMiniBtn('خطة المراجعة', Icons.nightlight_outlined, _openRevisionPlan),
                    _planMiniBtn('منبه الفجر', Icons.alarm, _openSmartAlarm),
                    _planMiniBtn('ملاحظاتي', Icons.menu_book_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartNotesScreen()))),
                    _planMiniBtn('الكل', Icons.apps, _openAllPlanHub),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        if (_lastLessonTitle.isNotEmpty) ...[
          Card(
            color: widget.isDarkMode ? const Color(0xFF132D46) : const Color(0xFFEAF3FB),
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: DarbTheme.primaryBlue, child: Icon(Icons.play_circle_fill_rounded, color: Colors.white)),
              title: Text('أكمل مذاكرتك: $_lastLessonTitle', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              subtitle: Text('المادة: $_lastLessonSubject', style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 15),
              onTap: () => setState(() => _tabIndex = 1),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openMistakeBank,
                icon: const Icon(Icons.error_outline_rounded, color: Colors.red, size: 18),
                label: const Text('بنك الأخطاء', style: TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openQuizChallenge,
                icon: const Icon(Icons.bolt_rounded, color: Colors.amber, size: 18),
                label: const Text('تحدّي 1 ضد 1', style: TextStyle(fontSize: 12.5)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: widget.isDarkMode ? const BorderSide(color: Colors.white12) : BorderSide.none,
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.withOpacity(0.15),
              child: const Text('🌱', style: TextStyle(fontSize: 20)),
            ),
            title: const Text('نسخة أفضل — حديقتي وزادك الإيماني', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text('أشجارك: $_gardenTrees 🌳 • الورد والأذكار والمساحة الخاصة'),
            trailing: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.green),
              onPressed: _openGarden,
              child: const Text('افتح'),
            ),
            onTap: _openGarden,
          ),
        ),
        if (_pendingSync.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            color: Colors.orange.withOpacity(0.12),
            child: ListTile(
              leading: const Icon(Icons.sync_problem_rounded, color: Colors.orange),
              title: Text('وضع أوفلاين: ${_pendingSync.length} نتائج بانتظار المزامنة', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              trailing: TextButton(onPressed: _syncNow, child: const Text('مزامنة')),
            ),
          ),
        ],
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
                        subjectId: item['subject_id']?.toString() ?? '',
                        subjectName: item['subject_name'] ?? '',
                        lesson: item,
                        accentColor: DarbTheme.primaryBlue,
                        isCompleted: false,
                      ),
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

class _AllPlanHubScreen extends StatefulWidget {
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenGarden;
  final VoidCallback onOpenAi;

  const _AllPlanHubScreen({
    required this.onOpenSchedule,
    required this.onOpenTasks,
    required this.onOpenGarden,
    required this.onOpenAi,
  });

  @override
  State<_AllPlanHubScreen> createState() => _AllPlanHubScreenState();
}

class _AllPlanHubScreenState extends State<_AllPlanHubScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final items = [
      {'cat': 'organize', 'title': 'أستاذك الذكي', 'sub': 'يشرح لك الدرس خطوة بخطوة', 'icon': Icons.psychology_sharp, 'tap': widget.onOpenAi},
      {'cat': 'habits', 'title': 'عاداتي اليومية', 'sub': 'عاداتك الصحية والدينية والدراسية', 'icon': Icons.track_changes_rounded, 'tap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyHabitsScreen()))},
      {'cat': 'habits', 'title': 'نسخة أفضل (حديقتي)', 'sub': 'حاسب نفسك، مصروفي، فضفضة، والورد والأذكار', 'icon': Icons.spa_outlined, 'tap': widget.onOpenGarden},
      {'cat': 'organize', 'title': 'أنشئ جدول مذاكرة', 'sub': 'جدول الأسبوع بموادك وتذكيراته', 'icon': Icons.calendar_month, 'tap': widget.onOpenSchedule},
      {'cat': 'today', 'title': 'مخطط اليوم', 'sub': 'هدفك اليومي وأهم ثلاثة أهداف ومهامك', 'icon': Icons.edit_calendar, 'tap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyPlannerScreen()))},
      {'cat': 'organize', 'title': 'خطة المراجعة', 'sub': 'المراجعة المتباعدة وبنك الأخطاء', 'icon': Icons.nightlight_outlined, 'tap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RevisionPlanScreen()))},
      {'cat': 'today', 'title': 'منبه الفجر والامتحان', 'sub': 'منبه قبل الفجر بتحدي رياضي أو حركي', 'icon': Icons.alarm, 'tap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartAlarmScreen()))},
      {'cat': 'organize', 'title': 'ملاحظاتي الذكية', 'sub': 'ملخصاتك وقواعدك المحفوظة', 'icon': Icons.menu_book_outlined, 'tap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartNotesScreen()))},
      {'cat': 'habits', 'title': 'تقدمي الأسبوعي', 'sub': 'ساعات التركيز والأشجار المزروعة', 'icon': Icons.trending_up, 'tap': widget.onOpenGarden},
    ];

    final filtered = _filter == 'all' ? items : items.where((e) => e['cat'] == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('خطتي — كل الأدوات')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(label: const Text('الكل'), selected: _filter == 'all', onSelected: (_) => setState(() => _filter = 'all')),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('نظم مذاكرتك'), selected: _filter == 'organize', onSelected: (_) => setState(() => _filter = 'organize')),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('يومك وامتحاناتك'), selected: _filter == 'today', onSelected: (_) => setState(() => _filter = 'today')),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('تقدمك وعاداتك'), selected: _filter == 'habits', onSelected: (_) => setState(() => _filter = 'habits')),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.4,
              ),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final item = filtered[i];
                return InkWell(
                  onTap: item['tap'] as VoidCallback,
                  borderRadius: BorderRadius.circular(16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(item['icon'] as IconData, color: DarbTheme.primaryBlue),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(item['sub'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
