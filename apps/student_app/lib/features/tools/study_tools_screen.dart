import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';

// 1. Pomodoro Study Timer
class PomodoroTimerScreen extends StatefulWidget {
  const PomodoroTimerScreen({super.key});

  @override
  State<PomodoroTimerScreen> createState() => _PomodoroTimerScreenState();
}

class _PomodoroTimerScreenState extends State<PomodoroTimerScreen> {
  int _presetMinutes = 25;
  int _secondsLeft = 25 * 60;
  bool _running = false;
  Timer? _timer;
  int _todayMinutes = 0;

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _todayMinutes = prefs.getInt('study_minutes_today') ?? 0);
  }

  Future<void> _addCompletedMinutes(int mins) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt('study_minutes_today') ?? 0) + mins;
    await prefs.setInt('study_minutes_today', next);
    if (mounted) setState(() => _todayMinutes = next);
  }

  void _selectPreset(int mins) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _presetMinutes = mins;
      _secondsLeft = mins * 60;
    });
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() {
          _running = false;
          _secondsLeft = 0;
        });
        _addCompletedMinutes(_presetMinutes);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('أحسنت! أكملت جلسة $_presetMinutes دقيقة مذاكرة.')),
          );
        }
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');
    final total = _presetMinutes * 60;
    final progress = total == 0 ? 0.0 : (_secondsLeft / total);

    return Scaffold(
      appBar: AppBar(title: const Text('مؤقت المذاكرة')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(label: const Text('25 د تركيز'), selected: _presetMinutes == 25, onSelected: (_) => _selectPreset(25)),
                ChoiceChip(label: const Text('45 د حصة'), selected: _presetMinutes == 45, onSelected: (_) => _selectPreset(45)),
                ChoiceChip(label: const Text('5 د راحة'), selected: _presetMinutes == 5, onSelected: (_) => _selectPreset(5)),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      backgroundColor: isDark ? Colors.white12 : DarbTheme.lightBlue,
                      valueColor: const AlwaysStoppedAnimation<Color>(DarbTheme.primaryBlue),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$mm:$ss', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold)),
                      Text(_running ? 'جاري التركيز...' : 'جاهز للبدء', style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _running ? Colors.orange : DarbTheme.primaryBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  ),
                  onPressed: _toggle,
                  icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                  label: Text(_running ? 'إيقاف مؤقت' : 'ابدأ الجلسة', style: const TextStyle(fontSize: 16)),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _selectPreset(_presetMinutes),
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.timer_outlined, color: DarbTheme.primaryBlue),
                title: const Text('إجمالي التركيز المسجل'),
                trailing: Text('$_todayMinutes دقيقة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 2. Inheritance Calculator (حاسبة المواريث)
class InheritanceCalculatorScreen extends StatefulWidget {
  const InheritanceCalculatorScreen({super.key});

  @override
  State<InheritanceCalculatorScreen> createState() => _InheritanceCalculatorScreenState();
}

class _InheritanceCalculatorScreenState extends State<InheritanceCalculatorScreen> {
  final _estateCtrl = TextEditingController(text: '24');
  bool _deceasedIsMale = true;
  bool _hasSpouse = true;
  bool _hasFather = false;
  bool _hasMother = true;
  int _sons = 1;
  int _daughters = 1;
  int _fullBrothers = 0;
  List<Map<String, String>> _results = [];

  void _calculate() {
    final total = double.tryParse(_estateCtrl.text.trim()) ?? 0;
    if (total <= 0) return;

    final hasDescendant = _sons > 0 || _daughters > 0;
    final hasMaleDescendant = _sons > 0;
    double used = 0;
    final rows = <Map<String, String>>[];

    // Spouse
    if (_hasSpouse) {
      final frac = _deceasedIsMale ? (hasDescendant ? 1 / 8 : 1 / 4) : (hasDescendant ? 1 / 4 : 1 / 2);
      final fracTxt = _deceasedIsMale ? (hasDescendant ? '1/8' : '1/4') : (hasDescendant ? '1/4' : '1/2');
      used += frac;
      rows.add({
        'heir': _deceasedIsMale ? 'الزوجة' : 'الزوج',
        'share': fracTxt,
        'amount': (total * frac).toStringAsFixed(2),
        'reason': hasDescendant ? 'لوجود الفرع الوارث' : 'لعدم وجود الفرع الوارث',
      });
    }

    // Mother
    double motherFrac = 0;
    String motherTxt = '';
    String motherReason = '';
    if (_hasMother) {
      final isUmariyyah = _hasFather && _hasSpouse && !hasDescendant && _fullBrothers < 2;
      if (hasDescendant || _fullBrothers >= 2) {
        motherFrac = 1 / 6;
        motherTxt = '1/6';
        motherReason = hasDescendant ? 'لوجود الفرع الوارث' : 'لوجود جمع من الإخوة';
      } else if (isUmariyyah) {
        final remAfterSpouse = 1 - used;
        motherFrac = remAfterSpouse / 3;
        motherTxt = '1/3 الباقي';
        motherReason = 'المسألة العمرية (مع الأب وأحد الزوجين)';
      } else {
        motherFrac = 1 / 3;
        motherTxt = '1/3';
        motherReason = 'لعدم الفرع الوارث وجمع الإخوة';
      }
      used += motherFrac;
      rows.add({
        'heir': 'الأم',
        'share': motherTxt,
        'amount': (total * motherFrac).toStringAsFixed(2),
        'reason': motherReason,
      });
    }

    // Father
    if (_hasFather) {
      if (hasMaleDescendant) {
        const frac = 1 / 6;
        used += frac;
        rows.add({'heir': 'الأب', 'share': '1/6', 'amount': (total * frac).toStringAsFixed(2), 'reason': 'فرضاً لوجود الفرع المذكر'});
      } else if (_daughters > 0) {
        final fixed = 1 / 6;
        final rem = (1 - used - fixed).clamp(0.0, 1.0);
        // Daughters take 1/2 or 2/3 first if no sons
        final dFrac = _daughters == 1 ? 1 / 2 : 2 / 3;
        final fatherRem = (1 - used - fixed - dFrac).clamp(0.0, 1.0);
        final fatherTotal = fixed + fatherRem;
        used += fatherTotal;
        rows.add({'heir': 'الأب', 'share': '1/6 + الباقي', 'amount': (total * fatherTotal).toStringAsFixed(2), 'reason': 'فرضاً وتعصيباً مع الفرع المؤنث'});
      } else {
        final rem = (1 - used).clamp(0.0, 1.0);
        used += rem;
        rows.add({'heir': 'الأب', 'share': 'الباقي تعصيباً', 'amount': (total * rem).toStringAsFixed(2), 'reason': 'لعدم وجود الفرع الوارث'});
      }
    }

    // Descendants
    if (_sons > 0 && _daughters > 0) {
      final rem = (1 - used).clamp(0.0, 1.0);
      final units = (_sons * 2) + _daughters;
      final oneUnit = rem / units;
      rows.add({
        'heir': 'الأبناء ($_sons)',
        'share': 'تعصيب (للذكر مثل حظ الأنثيين)',
        'amount': (total * oneUnit * 2 * _sons).toStringAsFixed(2),
        'reason': 'لكل ابن ${(total * oneUnit * 2).toStringAsFixed(2)}',
      });
      rows.add({
        'heir': 'البنات ($_daughters)',
        'share': 'تعصيب مع الابن',
        'amount': (total * oneUnit * _daughters).toStringAsFixed(2),
        'reason': 'لكل بنت ${(total * oneUnit).toStringAsFixed(2)}',
      });
      used += rem;
    } else if (_sons > 0) {
      final rem = (1 - used).clamp(0.0, 1.0);
      rows.add({'heir': 'الأبناء ($_sons)', 'share': 'الباقي تعصيباً', 'amount': (total * rem).toStringAsFixed(2), 'reason': 'بالتساوي بين الذكور'});
      used += rem;
    } else if (_daughters > 0) {
      final dFrac = _daughters == 1 ? 1 / 2 : 2 / 3;
      final actual = dFrac.clamp(0.0, 1 - used);
      used += actual;
      rows.add({
        'heir': 'البنات ($_daughters)',
        'share': _daughters == 1 ? '1/2' : '2/3',
        'amount': (total * actual).toStringAsFixed(2),
        'reason': _daughters == 1 ? 'فرض الواحدة المنفردة' : 'فرض الجمع الصافي من البنات',
      });
    }

    // Full brothers
    if (_fullBrothers > 0) {
      if (_hasFather || hasMaleDescendant) {
        rows.add({'heir': 'الإخوة الأشقاء ($_fullBrothers)', 'share': 'لا يرثون', 'amount': '0', 'reason': _hasFather ? 'محجوبون بالأب' : 'محجوبون بالابن'});
      } else {
        final rem = (1 - used).clamp(0.0, 1.0);
        rows.add({'heir': 'الإخوة الأشقاء ($_fullBrothers)', 'share': 'الباقي تعصيباً', 'amount': (total * rem).toStringAsFixed(2), 'reason': 'عصبة بالنفس لعدم الحاجب'});
      }
    }

    setState(() => _results = rows);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة المواريث')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _estateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'قيمة التركة (مبلغ أو أفدنة بعد الديون والوصية)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('المتوفى: رجل'),
                          selected: _deceasedIsMale,
                          onSelected: (_) => setState(() => _deceasedIsMale = true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('المتوفى: امرأة'),
                          selected: !_deceasedIsMale,
                          onSelected: (_) => setState(() => _deceasedIsMale = false),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    dense: true,
                    title: Text(_deceasedIsMale ? 'توجد زوجة' : 'يوجد زوج'),
                    value: _hasSpouse,
                    onChanged: (v) => setState(() => _hasSpouse = v),
                  ),
                  SwitchListTile(dense: true, title: const Text('يوجد أب'), value: _hasFather, onChanged: (v) => setState(() => _hasFather = v)),
                  SwitchListTile(dense: true, title: const Text('توجد أم'), value: _hasMother, onChanged: (v) => setState(() => _hasMother = v)),
                  _counterRow('عدد الأبناء الذكور', _sons, (v) => setState(() => _sons = v)),
                  _counterRow('عدد البنات', _daughters, (v) => setState(() => _daughters = v)),
                  _counterRow('عدد الإخوة الأشقاء', _fullBrothers, (v) => setState(() => _fullBrothers = v)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 12)),
                      onPressed: _calculate,
                      icon: const Icon(Icons.balance),
                      label: const Text('احسب الأنصبة الشرعية'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('توزيع التركة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ..._results.map((r) => Card(
                  child: ListTile(
                    title: Text('${r['heir']}  —  ${r['share']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(r['reason'] ?? ''),
                    trailing: Text(r['amount'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _counterRow(String label, int val, ValueChanged<int> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Row(
          children: [
            IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: val > 0 ? () => onChanged(val - 1) : null),
            Text('$val', style: const TextStyle(fontWeight: FontWeight.bold)),
            IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => onChanged(val + 1)),
          ],
        ),
      ],
    );
  }
}

// 3. Smart Notes Screen (ملاحظاتي)
class SmartNotesScreen extends StatefulWidget {
  const SmartNotesScreen({super.key});

  @override
  State<SmartNotesScreen> createState() => _SmartNotesScreenState();
}

class _SmartNotesScreenState extends State<SmartNotesScreen> {
  List<Map<String, String>> _notes = [];
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('darb_smart_notes');
    if (raw != null && mounted) {
      final list = jsonDecode(raw) as List;
      setState(() => _notes = list.map((e) => Map<String, String>.from(e as Map)).toList());
    }
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('darb_smart_notes', jsonEncode(_notes));
  }

  void _addNote() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ملاحظة جديدة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'العنوان / المادة')),
            const SizedBox(height: 8),
            TextField(controller: _bodyCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'الملاحظة أو القاعدة المهمة')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              if (_titleCtrl.text.trim().isEmpty) return;
              setState(() {
                _notes.insert(0, {'title': _titleCtrl.text.trim(), 'body': _bodyCtrl.text.trim()});
              });
              _titleCtrl.clear();
              _bodyCtrl.clear();
              _saveAll();
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ملاحظاتي الذكية')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: DarbTheme.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: _addNote,
        icon: const Icon(Icons.add),
        label: const Text('ملاحظة جديدة'),
      ),
      body: _notes.isEmpty
          ? const Center(child: Text('لا توجد ملاحظات بعد. أضف ملخصاتك السريعة هنا!'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _notes.length,
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  title: Text(_notes[i]['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(_notes[i]['body'] ?? ''),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      setState(() => _notes.removeAt(i));
                      _saveAll();
                    },
                  ),
                ),
              ),
            ),
    );
  }
}
