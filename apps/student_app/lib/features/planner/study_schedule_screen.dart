import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/theme/darb_theme.dart';

class StudyScheduleScreen extends StatefulWidget {
  const StudyScheduleScreen({super.key});

  @override
  State<StudyScheduleScreen> createState() => _StudyScheduleScreenState();
}

class _StudyScheduleScreenState extends State<StudyScheduleScreen> {
  static const _planKey = 'darb_study_plan_v2';
  static const _sessionsKey = 'darb_session_summaries_v1';

  bool _hasPlan = false;
  int _step = 0; // 0..8 (9 steps)

  // Wizard State
  DateTime _examDate = DateTime(2027, 4, 24, 14, 0);
  final List<String> _allDays = const ['السبت', 'الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'];
  final Set<String> _restDays = {'الجمعة'};
  List<String> _availableSubjects = [
    'التربية الإسلامية',
    'اللغة العربية',
    'اللغة الإنجليزية',
    'الرياضيات المتخصصة',
    'علوم الفيزياء',
    'علوم الكيمياء',
    'الأحياء',
  ];
  Set<String> _selectedSubjects = {
    'التربية الإسلامية',
    'اللغة العربية',
    'اللغة الإنجليزية',
    'الرياضيات المتخصصة',
    'علوم الفيزياء',
    'علوم الكيمياء',
  };
  final Set<String> _prioritySubjects = {'الرياضيات المتخصصة', 'علوم الفيزياء'};
  bool _autoDailyLoad = true;
  int _fixedMinutes = 120;
  int _subjectsPerDay = 2;
  int _revisionWeeks = 5;
  String _studySlot = 'مساءً (7:30 م)';
  int _reminderHour = 19;
  int _reminderMinute = 30;
  bool _quizAfterReading = true;
  bool _reviewMistakes = true;
  bool _reminderEnabled = true;

  // Weekly stats & session summaries
  List<Map<String, dynamic>> _sessionLogs = [];

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _loadSubjectsFromDb();
  }

  Future<void> _loadSubjectsFromDb() async {
    try {
      final data = await Supabase.instance.client
          .from('subjects')
          .select('name_ar')
          .eq('is_published', true)
          .order('sort_order');
      final names = (data as List).map((e) => e['name_ar'].toString()).toSet().toList();
      if (names.isNotEmpty && mounted) {
        setState(() {
          _availableSubjects = names;
          if (!_hasPlan) _selectedSubjects = names.take(6).toSet();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPlan = prefs.getString(_planKey);
    final rawLogs = prefs.getString(_sessionsKey);
    if (rawLogs != null) {
      _sessionLogs = List<Map<String, dynamic>>.from(jsonDecode(rawLogs) as List);
    }
    if (rawPlan != null) {
      final p = jsonDecode(rawPlan) as Map<String, dynamic>;
      setState(() {
        _hasPlan = true;
        _examDate = DateTime.tryParse(p['examDate'] ?? '') ?? _examDate;
        _restDays
          ..clear()
          ..addAll(List<String>.from(p['restDays'] ?? ['الجمعة']));
        _selectedSubjects = Set<String>.from(p['selectedSubjects'] ?? _selectedSubjects);
        _prioritySubjects
          ..clear()
          ..addAll(Set<String>.from(p['prioritySubjects'] ?? []));
        _autoDailyLoad = p['autoDailyLoad'] ?? true;
        _fixedMinutes = p['fixedMinutes'] ?? 120;
        _subjectsPerDay = p['subjectsPerDay'] ?? 2;
        _revisionWeeks = p['revisionWeeks'] ?? 5;
        _studySlot = p['studySlot'] ?? 'مساءً (7:30 م)';
        _reminderHour = p['reminderHour'] ?? 19;
        _reminderMinute = p['reminderMinute'] ?? 30;
        _quizAfterReading = p['quizAfterReading'] ?? true;
        _reviewMistakes = p['reviewMistakes'] ?? true;
        _reminderEnabled = p['reminderEnabled'] ?? true;
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _savePlan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _planKey,
      jsonEncode({
        'examDate': _examDate.toIso8601String(),
        'restDays': _restDays.toList(),
        'selectedSubjects': _selectedSubjects.toList(),
        'prioritySubjects': _prioritySubjects.toList(),
        'autoDailyLoad': _autoDailyLoad,
        'fixedMinutes': _fixedMinutes,
        'subjectsPerDay': _subjectsPerDay,
        'revisionWeeks': _revisionWeeks,
        'studySlot': _studySlot,
        'reminderHour': _reminderHour,
        'reminderMinute': _reminderMinute,
        'quizAfterReading': _quizAfterReading,
        'reviewMistakes': _reviewMistakes,
        'reminderEnabled': _reminderEnabled,
      }),
    );
    if (_reminderEnabled) {
      final firstSub = _selectedSubjects.isNotEmpty ? _selectedSubjects.first : 'المذاكرة اليومية';
      await NotificationService.scheduleDailyReminder(_reminderHour, _reminderMinute, firstSub);
    } else {
      await NotificationService.cancelAll();
    }
    setState(() => _hasPlan = true);
  }

  Future<void> _logSessionSummary(String subject) async {
    final noteCtrl = TextEditingController();
    int mins = 45;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('ملخص جلسة: $subject'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('المدة: '),
                  DropdownButton<int>(
                    value: mins,
                    items: [25, 45, 60, 90, 120].map((m) => DropdownMenuItem(value: m, child: Text('$m دقيقة'))).toList(),
                    onChanged: (v) { if (v != null) setD(() => mins = v); },
                  ),
                ],
              ),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'أهم ما أنجزته / فهمته في هذه الجلسة',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
              onPressed: () async {
                final entry = {
                  'subject': subject,
                  'minutes': mins,
                  'summary': noteCtrl.text.trim().isEmpty ? 'أتممت الجلسة بنجاح' : noteCtrl.text.trim(),
                  'date': DateTime.now().toIso8601String(),
                };
                setState(() => _sessionLogs.insert(0, entry));
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(_sessionsKey, jsonEncode(_sessionLogs));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ ملخص الجلسة وإضافته لإنجازات الأسبوع!')),
                  );
                }
              },
              child: const Text('حفظ الملخص'),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _todaySubjects() {
    final list = _selectedSubjects.toList();
    if (list.isEmpty) return [];
    final sorted = [
      ...list.where((s) => _prioritySubjects.contains(s)),
      ...list.where((s) => !_prioritySubjects.contains(s)),
    ];
    final dayOffset = DateTime.now().weekday;
    final res = <String>[];
    for (int i = 0; i < _subjectsPerDay && i < sorted.length; i++) {
      res.add(sorted[(dayOffset + i) % sorted.length]);
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_hasPlan ? 'خطتي اليومية حتى الامتحان' : 'إعداد خطة مذاكرتك (${_step + 1} من 9)'),
        actions: [
          if (_hasPlan)
            TextButton.icon(
              onPressed: () => setState(() {
                _hasPlan = false;
                _step = 0;
              }),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('تعديل الخطة'),
            ),
        ],
      ),
      body: _hasPlan ? _buildDashboard() : _buildWizard(),
    );
  }

  Widget _buildWizard() {
    final daysLeft = _examDate.difference(DateTime.now()).inDays;
    final stepTitles = [
      'متى امتحانك؟',
      'أي أيام تذاكر؟',
      'ما المواد في خطتك؟',
      'ما المواد الأهم لك؟',
      'كم تذاكر في اليوم؟',
      'كم مادة في اليوم؟',
      'كم أسبوعاً للمراجعة الأخيرة؟',
      'متى تذاكر عادةً؟',
      'مهام إضافية وتذكير',
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: (_step + 1) / 9, color: DarbTheme.primaryBlue),
          const SizedBox(height: 16),
          Text(stepTitles[_step], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: _buildStepBody(daysLeft),
            ),
          ),
          Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step--),
                    child: const Text('السابق'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () {
                    if (_step < 8) {
                      setState(() => _step++);
                    } else {
                      _savePlan();
                    }
                  },
                  child: Text(_step < 8 ? 'التالي' : 'حفظ وإنشاء الخطة'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody(int daysLeft) {
    switch (_step) {
      case 0:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text('$daysLeft', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                const Text('يوماً حتى الامتحان'),
                const SizedBox(height: 10),
                Text('${_examDate.year}/${_examDate.month}/${_examDate.day} — الساعة 2:00 عصراً', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today),
                  label: const Text('اختر تاريخاً آخر'),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _examDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2029),
                    );
                    if (picked != null) {
                      setState(() => _examDate = DateTime(picked.year, picked.month, picked.day, 14, 0));
                    }
                  },
                ),
              ],
            ),
          ),
        );
      case 1:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allDays.map((d) {
            final isRest = _restDays.contains(d);
            return ChoiceChip(
              label: Text(isRest ? '$d (راحة 🌙)' : '$d ✓'),
              selected: !isRest,
              onSelected: (_) => setState(() => isRest ? _restDays.remove(d) : _restDays.add(d)),
            );
          }).toList(),
        );
      case 2:
        return Column(
          children: _availableSubjects.map((s) {
            return CheckboxListTile(
              title: Text(s),
              value: _selectedSubjects.contains(s),
              onChanged: (v) => setState(() => v == true ? _selectedSubjects.add(s) : _selectedSubjects.remove(s)),
            );
          }).toList(),
        );
      case 3:
        return Column(
          children: _selectedSubjects.map((s) {
            final fav = _prioritySubjects.contains(s);
            return ListTile(
              title: Text(s),
              trailing: Icon(fav ? Icons.star : Icons.star_border, color: fav ? Colors.amber : null),
              onTap: () => setState(() => fav ? _prioritySubjects.remove(s) : _prioritySubjects.add(s)),
            );
          }).toList(),
        );
      case 4:
        return Column(
          children: [
            RadioListTile<bool>(
              title: const Text('تلقائي (يحسب حسب الأيام المتبقية للامتحان)'),
              value: true,
              groupValue: _autoDailyLoad,
              onChanged: (v) => setState(() => _autoDailyLoad = v ?? true),
            ),
            RadioListTile<bool>(
              title: const Text('وقت ثابت يومياً'),
              value: false,
              groupValue: _autoDailyLoad,
              onChanged: (v) => setState(() => _autoDailyLoad = v ?? false),
            ),
            if (!_autoDailyLoad)
              DropdownButton<int>(
                value: _fixedMinutes,
                items: [60, 90, 120, 180, 240].map((m) => DropdownMenuItem(value: m, child: Text('$m دقيقة يومياً'))).toList(),
                onChanged: (v) { if (v != null) setState(() => _fixedMinutes = v); },
              ),
          ],
        );
      case 5:
        return Column(
          children: [1, 2, 3].map((n) {
            final labels = {1: 'مادة واحدة (تركيز أعمق)', 2: 'مادتان (توازن يومي)', 3: 'ثلاث مواد (تنويع أكبر)'};
            return RadioListTile<int>(
              title: Text(labels[n]!),
              value: n,
              groupValue: _subjectsPerDay,
              onChanged: (v) => setState(() => _subjectsPerDay = v ?? 2),
            );
          }).toList(),
        );
      case 6:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('$_revisionWeeks أسابيع للمراجعة الأخيرة', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(onPressed: () { if (_revisionWeeks > 1) setState(() => _revisionWeeks--); }, icon: const Icon(Icons.remove_circle_outline)),
                    Text('$_revisionWeeks', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () { if (_revisionWeeks < 12) setState(() => _revisionWeeks++); }, icon: const Icon(Icons.add_circle_outline)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('المرحلة الأولى: القراءة والاستيعاب • المرحلة الأخيرة: المراجعة الشاملة', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        );
      case 7:
        final slots = [
          {'label': 'صباحاً (7:00 ص)', 'h': 7, 'm': 0},
          {'label': 'بعد المدرسة (3:30 م)', 'h': 15, 'm': 30},
          {'label': 'مساءً (7:30 م)', 'h': 19, 'm': 30},
          {'label': 'قبل النوم (9:30 م)', 'h': 21, 'm': 30},
        ];
        return Column(
          children: slots.map((sl) {
            return RadioListTile<String>(
              title: Text(sl['label'] as String),
              value: sl['label'] as String,
              groupValue: _studySlot,
              onChanged: (v) => setState(() {
                _studySlot = v!;
                _reminderHour = sl['h'] as int;
                _reminderMinute = sl['m'] as int;
              }),
            );
          }).toList(),
        );
      default:
        return Column(
          children: [
            SwitchListTile(
              title: const Text('اختبار قصير بعد القراءة'),
              value: _quizAfterReading,
              onChanged: (v) => setState(() => _quizAfterReading = v),
            ),
            SwitchListTile(
              title: const Text('مراجعة أخطائي تلقائياً'),
              value: _reviewMistakes,
              onChanged: (v) => setState(() => _reviewMistakes = v),
            ),
            SwitchListTile(
              title: const Text('تفعيل تذكير المذاكرة اليومي'),
              subtitle: Text('ينبهك عند موعد الجلسة: $_studySlot'),
              value: _reminderEnabled,
              onChanged: (v) => setState(() => _reminderEnabled = v),
            ),
          ],
        );
    }
  }

  Widget _buildDashboard() {
    final daysLeft = _examDate.difference(DateTime.now()).inDays;
    final totalMins = _sessionLogs.fold<int>(0, (acc, e) => acc + ((e['minutes'] as int?) ?? 0));
    final todayList = _todaySubjects();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Weekly Progress & Achievements
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('إنجازات الأسبوع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Chip(label: Text('متبقي $daysLeft يوماً')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _miniStat('دقيقة مذاكرة', '$totalMins')),
                    Expanded(child: _miniStat('جلسات منجزة', '${_sessionLogs.length}')),
                    Expanded(child: _miniStat('هدف الأسبوع', '${(_sessionLogs.length * 20).clamp(0, 100)}%')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: _allDays.map((d) {
                    final isRest = _restDays.contains(d);
                    return Column(
                      children: [
                        Text(d.substring(0, 3), style: const TextStyle(fontSize: 11)),
                        const SizedBox(height: 4),
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: isRest ? Colors.grey.withOpacity(0.2) : DarbTheme.lightBlue,
                          child: Text(isRest ? '🌙' : '✓', style: const TextStyle(fontSize: 11, color: DarbTheme.deepBlue)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Reminder Card
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('تذكير المذاكرة اليومي', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('الموعد المحدد: $_studySlot'),
                value: _reminderEnabled,
                onChanged: (v) async {
                  setState(() => _reminderEnabled = v);
                  await _savePlan();
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('إرسال إشعار تذكير تجريبي الآن'),
                  onPressed: () => NotificationService.showSessionReminderNow(
                    todayList.isNotEmpty ? todayList.first : 'المذاكرة اليومية',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Today's Sessions + Session Summary Logger
        const Text('جلسات اليوم (اكتب ملخصاً بعد كل جلسة)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        ...todayList.map((sub) => Card(
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline, color: DarbTheme.primaryBlue),
                title: Text(sub, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(_prioritySubjects.contains(sub) ? 'مادة أولوية ⭐' : 'جلسة مجدولة'),
                trailing: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                  onPressed: () => _logSessionSummary(sub),
                  child: const Text('ملخص الجلسة'),
                ),
              ),
            )),

        if (_sessionLogs.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('سجل ملخصات الجلسات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          ..._sessionLogs.take(10).map((log) => Card(
                child: ListTile(
                  leading: const Icon(Icons.summarize_outlined, color: DarbTheme.primaryBlue),
                  title: Text('${log['subject']} (${log['minutes']} دقيقة)'),
                  subtitle: Text(log['summary'] ?? ''),
                ),
              )),
        ],
      ],
    );
  }

  Widget _miniStat(String lbl, String val) {
    return Column(
      children: [
        Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
        Text(lbl, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
