import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';
import '../tools/study_tools_screen.dart';
import 'study_schedule_screen.dart';

class DailyPlannerScreen extends StatefulWidget {
  const DailyPlannerScreen({super.key});

  @override
  State<DailyPlannerScreen> createState() => _DailyPlannerScreenState();
}

class _DailyPlannerScreenState extends State<DailyPlannerScreen> {
  DateTime _selectedDate = DateTime.now();
  final _mainGoalCtrl = TextEditingController();
  final List<TextEditingController> _top3Ctrls = List.generate(3, (_) => TextEditingController());
  final List<bool> _top3Done = [false, false, false];

  static const _studyItems = [
    'حل أسئلة أو تمارين',
    'مراجعة درس أو فصل',
    'حفظ وتثبيت',
    'مراجعة الأخطاء',
    'تلخيص أهم النقاط',
  ];
  final List<bool> _studyDone = List.filled(5, false);

  int _targetMinutes = 120;
  int _completedMinutes = 0;
  String _mood = '';
  final _keyInfoCtrl = TextEditingController();
  final _hardPointCtrl = TextEditingController();
  final _needsReviewCtrl = TextEditingController();
  int _focusStars = 0;
  int _achievementStars = 0;
  final _tomorrowFirstCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String get _dateKey =>
      'darb_daily_planner_${_selectedDate.year}_${_selectedDate.month}_${_selectedDate.day}';

  @override
  void initState() {
    super.initState();
    _loadDay();
  }

  @override
  void dispose() {
    _mainGoalCtrl.dispose();
    for (final c in _top3Ctrls) {
      c.dispose();
    }
    _keyInfoCtrl.dispose();
    _hardPointCtrl.dispose();
    _needsReviewCtrl.dispose();
    _tomorrowFirstCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDay() async {
    final prefs = await SharedPreferences.getInstance();
    final mins = prefs.getInt('study_minutes_today') ?? 0;
    final raw = prefs.getString(_dateKey);
    if (raw == null) {
      if (mounted) {
        setState(() {
          _mainGoalCtrl.clear();
          for (var i = 0; i < 3; i++) {
            _top3Ctrls[i].clear();
            _top3Done[i] = false;
          }
          for (var i = 0; i < 5; i++) {
            _studyDone[i] = false;
          }
          _targetMinutes = 120;
          _completedMinutes = mins;
          _mood = '';
          _keyInfoCtrl.clear();
          _hardPointCtrl.clear();
          _needsReviewCtrl.clear();
          _focusStars = 0;
          _achievementStars = 0;
          _tomorrowFirstCtrl.clear();
          _notesCtrl.clear();
        });
      }
      return;
    }
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _mainGoalCtrl.text = m['main_goal']?.toString() ?? '';
          final t3 = (m['top3'] as List?) ?? [];
          final t3d = (m['top3_done'] as List?) ?? [];
          for (var i = 0; i < 3; i++) {
            _top3Ctrls[i].text = i < t3.length ? t3[i].toString() : '';
            _top3Done[i] = i < t3d.length ? (t3d[i] == true) : false;
          }
          final sd = (m['study_done'] as List?) ?? [];
          for (var i = 0; i < 5; i++) {
            _studyDone[i] = i < sd.length ? (sd[i] == true) : false;
          }
          _targetMinutes = (m['target_minutes'] as int?) ?? 120;
          _completedMinutes = mins;
          _mood = m['mood']?.toString() ?? '';
          _keyInfoCtrl.text = m['key_info']?.toString() ?? '';
          _hardPointCtrl.text = m['hard_point']?.toString() ?? '';
          _needsReviewCtrl.text = m['needs_review']?.toString() ?? '';
          _focusStars = (m['focus_stars'] as int?) ?? 0;
          _achievementStars = (m['achievement_stars'] as int?) ?? 0;
          _tomorrowFirstCtrl.text = m['tomorrow_first']?.toString() ?? '';
          _notesCtrl.text = m['notes']?.toString() ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _saveDay() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'main_goal': _mainGoalCtrl.text,
      'top3': _top3Ctrls.map((c) => c.text).toList(),
      'top3_done': _top3Done,
      'study_done': _studyDone,
      'target_minutes': _targetMinutes,
      'mood': _mood,
      'key_info': _keyInfoCtrl.text,
      'hard_point': _hardPointCtrl.text,
      'needs_review': _needsReviewCtrl.text,
      'focus_stars': _focusStars,
      'achievement_stars': _achievementStars,
      'tomorrow_first': _tomorrowFirstCtrl.text,
      'notes': _notesCtrl.text,
    };
    await prefs.setString(_dateKey, jsonEncode(data));
  }

  String _arabicWeekday(int wd) {
    const days = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    return days[(wd - 1).clamp(0, 6)];
  }

  String _arabicMonth(int m) {
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return months[(m - 1).clamp(0, 11)];
  }

  @override
  Widget build(BuildContext context) {
    final top3Filled = _top3Ctrls.where((c) => c.text.trim().isNotEmpty).length;
    final top3Completed = _top3Done.where((d) => d).length;
    final studyCompleted = _studyDone.where((d) => d).length;
    final timePoints = ((_completedMinutes / _targetMinutes).clamp(0.0, 1.0) * 4).round();
    final journalDone = (_keyInfoCtrl.text.trim().isNotEmpty || _focusStars > 0) ? 1 : 0;
    final totalScore = timePoints + top3Completed.clamp(0, 3) + (studyCompleted >= 3 ? 2 : (studyCompleted > 0 ? 1 : 0)) + journalDone;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مخطط اليوم'),
        actions: [
          IconButton(
            tooltip: 'حفظ المخطط',
            icon: const Icon(Icons.save_rounded),
            onPressed: () async {
              await _saveDay();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ مخطط اليوم بنجاح')));
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: DarbTheme.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              await _saveDay();
              if (context.mounted) {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _loadDay());
              }
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('ابدأ جلسة تركيز الآن', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () async {
                      await _saveDay();
                      setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
                      _loadDay();
                    },
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${_arabicWeekday(_selectedDate.weekday)} ${_selectedDate.day}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${_arabicMonth(_selectedDate.month)} ${_selectedDate.year}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () async {
                      await _saveDay();
                      setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
                      _loadDay();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('هدف اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 6),
          TextField(
            controller: _mainGoalCtrl,
            onChanged: (_) => _saveDay(),
            decoration: const InputDecoration(
              hintText: 'الهدف الأساسي لهذا اليوم...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text('أهم ثلاثة أهداف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
              ),
              Text('$top3Completed / $top3Filled', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          ...List.generate(3, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Checkbox(
                    value: _top3Done[i],
                    onChanged: (v) {
                      setState(() => _top3Done[i] = v ?? false);
                      _saveDay();
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _top3Ctrls[i],
                      onChanged: (_) => _saveDay(),
                      decoration: InputDecoration(
                        hintText: 'هدف ${i + 1}',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text('المذاكرة والمراجعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
              ),
              Text('$studyCompleted / 5', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: List.generate(_studyItems.length, (i) {
                return CheckboxListTile(
                  value: _studyDone[i],
                  title: Text(_studyItems[i]),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (v) {
                    setState(() => _studyDone[i] = v ?? false);
                    _saveDay();
                  },
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('وقت المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
                      ),
                      TextButton(
                        onPressed: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('تعديل هدف الدقائق اليومي'),
                              content: Wrap(
                                spacing: 8,
                                children: [60, 90, 120, 180, 240].map((m) {
                                  return ChoiceChip(
                                    label: Text('$m دقيقة'),
                                    selected: _targetMinutes == m,
                                    onSelected: (_) {
                                      setState(() => _targetMinutes = m);
                                      _saveDay();
                                      Navigator.pop(ctx);
                                    },
                                  );
                                }).toList(),
                              ),
                            ),
                          );
                        },
                        child: const Text('تغيير الهدف'),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: (_completedMinutes / _targetMinutes).clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 6),
                  Text('المُنجز: $_completedMinutes من $_targetMinutes دقيقة', style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text(
                    'تُحتسب هذه الدقائق من جلسات التركيز؛ يُنصح براحة 5–10 دقائق بعد كل جلسة و20–30 دقيقة بعد كل ثلاث جلسات.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StudyScheduleScreen())),
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('جدول المذاكرة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('حالتك أثناء المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 8),
          Row(
            children: [
              _moodBtn('ممتاز', '😄'),
              const SizedBox(width: 6),
              _moodBtn('جيد', '🙂'),
              const SizedBox(width: 6),
              _moodBtn('عادي', '😐'),
              const SizedBox(width: 6),
              _moodBtn('متعب', '😴'),
            ],
          ),
          const SizedBox(height: 14),
          const Text('ما تعلّمته اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 8),
          TextField(
            controller: _keyInfoCtrl,
            onChanged: (_) => _saveDay(),
            decoration: const InputDecoration(labelText: 'أهم معلومة جديدة', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _hardPointCtrl,
            onChanged: (_) => _saveDay(),
            decoration: const InputDecoration(labelText: 'أصعب نقطة واجهتني', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _needsReviewCtrl,
            onChanged: (_) => _saveDay(),
            decoration: const InputDecoration(labelText: 'نقطة تحتاج إلى مراجعة', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 14),
          const Text('تقييم اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
          _starRow('التركيز', _focusStars, (v) {
            setState(() => _focusStars = v);
            _saveDay();
          }),
          _starRow('الإنجاز', _achievementStars, (v) {
            setState(() => _achievementStars = v);
            _saveDay();
          }),
          const SizedBox(height: 12),
          const Text('نقطة بداية الغد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 8),
          TextField(
            controller: _tomorrowFirstCtrl,
            onChanged: (_) => _saveDay(),
            decoration: const InputDecoration(labelText: 'أول مادة أو درس ستبدأ به غداً', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesCtrl,
            onChanged: (_) => _saveDay(),
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'ملاحظات إضافية', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('إنجاز اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: DarbTheme.primaryBlue)),
                      ),
                      Text('$totalScore / 10', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _progressRow('وقت المذاكرة', timePoints, 4),
                  _progressRow('أهداف اليوم', top3Completed.clamp(0, 3), 3),
                  _progressRow('المذاكرة والمراجعة', studyCompleted >= 3 ? 2 : (studyCompleted > 0 ? 1 : 0), 2),
                  _progressRow('التدوين اليومي', journalDone, 1),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _moodBtn(String label, String emoji) {
    final selected = _mood == label;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _mood = label);
          _saveDay();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? DarbTheme.primaryBlue.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? DarbTheme.primaryBlue : Colors.grey.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _starRow(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        ...List.generate(5, (i) {
          final filled = i < value;
          return IconButton(
            icon: Icon(filled ? Icons.star_rounded : Icons.star_border_rounded, color: Colors.amber, size: 28),
            onPressed: () => onChanged(i + 1),
          );
        }),
      ],
    );
  }

  Widget _progressRow(String label, int val, int max) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: LinearProgressIndicator(
              value: (val / max).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Text('$val / $max', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
