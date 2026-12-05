import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';

// 1. Interactive Pomodoro Timer (Plant Growth OR Airplane Flight)
class PomodoroTimerScreen extends StatefulWidget {
  const PomodoroTimerScreen({super.key});

  @override
  State<PomodoroTimerScreen> createState() => _PomodoroTimerScreenState();
}

class _PomodoroTimerScreenState extends State<PomodoroTimerScreen> {
  int _presetMinutes = 25;
  int _secondsLeft = 25 * 60;
  bool _running = false;
  bool _isFlightMode = false;
  String _selectedPlant = 'أرز';
  String _fromCity = 'الخرطوم';
  String _toCity = 'بورتسودان';
  Timer? _timer;
  int _todayMinutes = 0;

  final _plants = ['أرز', 'شجرة الكاكي', 'جاكاراندا', 'لوتس', 'نرجس'];
  final _cities = ['الخرطوم', 'بورتسودان', 'ود مدني', 'الأبيض', 'القاهرة', 'الرياض'];

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _todayMinutes = prefs.getInt('study_minutes_today') ?? 0);
  }

  Future<void> _recordSuccess(int mins) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt('study_minutes_today') ?? 0) + mins;
    await prefs.setInt('study_minutes_today', next);
    final trees = (prefs.getInt('garden_trees_count') ?? 0) + 1;
    await prefs.setInt('garden_trees_count', trees);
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
        _recordSuccess(_presetMinutes);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isFlightMode
                  ? 'وصلت الطائرة إلى $_toCity! أكملت $_presetMinutes دقيقة مذاكرة.'
                  : 'أينعت شجرة $_selectedPlant! أكملت $_presetMinutes دقيقة مذاكرة.'),
            ),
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

  String _plantStageEmoji(double elapsedPct) {
    if (elapsedPct < 0.2) return '🌰';
    if (elapsedPct < 0.45) return '🌱';
    if (elapsedPct < 0.7) return '🌿';
    if (elapsedPct < 0.99) return '🪴';
    return '🌳';
  }

  String _plantStageText(double elapsedPct) {
    if (elapsedPct < 0.2) return 'بذرة $_selectedPlant في التربة...';
    if (elapsedPct < 0.45) return 'بدأت النبتة تنبت 🌱';
    if (elapsedPct < 0.7) return 'الأوراق تكبر مع تركيزك 🌿';
    if (elapsedPct < 0.99) return 'أوشكت الشجرة على الإثمار!';
    return 'شجرة $_selectedPlant مثمرة بالكامل 🌳';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');
    final total = _presetMinutes * 60;
    final elapsedPct = total == 0 ? 1.0 : ((total - _secondsLeft) / total).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: const Text('مؤقت المذاكرة التفاعلي')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, icon: Icon(Icons.park_outlined), label: Text('نبتة تنمو 🌱')),
              ButtonSegment(value: true, icon: Icon(Icons.flight_takeoff), label: Text('رحلة طائرة ✈️')),
            ],
            selected: {_isFlightMode},
            onSelectionChanged: (s) => setState(() => _isFlightMode = s.first),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              ChoiceChip(label: const Text('25 د تركيز'), selected: _presetMinutes == 25, onSelected: (_) => _selectPreset(25)),
              ChoiceChip(label: const Text('45 د حصة'), selected: _presetMinutes == 45, onSelected: (_) => _selectPreset(45)),
              ChoiceChip(label: const Text('60 د عميق'), selected: _presetMinutes == 60, onSelected: (_) => _selectPreset(60)),
            ],
          ),
          const SizedBox(height: 12),
          if (!_isFlightMode)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: _plants
                  .map((p) => ChoiceChip(label: Text(p), selected: _selectedPlant == p, onSelected: (_) => setState(() => _selectedPlant = p)))
                  .toList(),
            )
          else
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _fromCity,
                    decoration: const InputDecoration(labelText: 'من', border: OutlineInputBorder(), isDense: true),
                    items: _cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _fromCity = v);
                    },
                  ),
                ),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward)),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _toCity,
                    decoration: const InputDecoration(labelText: 'إلى', border: OutlineInputBorder(), isDense: true),
                    items: _cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _toCity = v);
                    },
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark ? DarbTheme.darkCard : DarbTheme.lightBlue,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: DarbTheme.primaryBlue.withOpacity(0.25)),
            ),
            child: Column(
              children: [
                if (!_isFlightMode) ...[
                  Text(_plantStageEmoji(elapsedPct), style: const TextStyle(fontSize: 72)),
                  const SizedBox(height: 8),
                  Text(_plantStageText(elapsedPct), style: const TextStyle(fontWeight: FontWeight.bold)),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fromCity, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Icon(Icons.flight_takeoff, color: DarbTheme.primaryBlue),
                      Text(_toCity, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: elapsedPct, minHeight: 10, borderRadius: BorderRadius.circular(8)),
                  const SizedBox(height: 8),
                  Text(elapsedPct >= 1.0 ? 'تم الهبوط بنجاح في $_toCity 🛬' : 'الرحلة قيد التحليق (${(elapsedPct * 100).round()}%)'),
                ],
                const SizedBox(height: 18),
                Text('$mm:$ss', style: const TextStyle(fontSize: 46, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _running ? Colors.orange : DarbTheme.primaryBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: _toggle,
                      icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                      label: Text(_running ? 'إيقاف مؤقت' : 'ابدأ الجلسة'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _selectPreset(_presetMinutes),
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.timer_outlined, color: DarbTheme.primaryBlue),
              title: const Text('إجمالي دقائق التركيز المسجلة'),
              trailing: Text('$_todayMinutes دقيقة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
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

    if (_hasMother) {
      final isUmariyyah = _hasFather && _hasSpouse && !hasDescendant && _fullBrothers < 2;
      double motherFrac;
      String motherTxt;
      String motherReason;
      if (hasDescendant || _fullBrothers >= 2) {
        motherFrac = 1 / 6;
        motherTxt = '1/6';
        motherReason = hasDescendant ? 'لوجود الفرع الوارث' : 'لوجود جمع من الإخوة';
      } else if (isUmariyyah) {
        motherFrac = (1 - used) / 3;
        motherTxt = '1/3 الباقي';
        motherReason = 'المسألة العمرية (مع الأب وأحد الزوجين)';
      } else {
        motherFrac = 1 / 3;
        motherTxt = '1/3';
        motherReason = 'لعدم الفرع الوارث وجمع الإخوة';
      }
      used += motherFrac;
      rows.add({'heir': 'الأم', 'share': motherTxt, 'amount': (total * motherFrac).toStringAsFixed(2), 'reason': motherReason});
    }

    if (_hasFather) {
      if (hasMaleDescendant) {
        const frac = 1 / 6;
        used += frac;
        rows.add({'heir': 'الأب', 'share': '1/6', 'amount': (total * frac).toStringAsFixed(2), 'reason': 'فرضاً لوجود الفرع المذكر'});
      } else if (_daughters > 0) {
        const fixed = 1 / 6;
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

    if (_sons > 0 && _daughters > 0) {
      final rem = (1 - used).clamp(0.0, 1.0);
      final units = (_sons * 2) + _daughters;
      final oneUnit = rem / units;
      rows.add({'heir': 'الأبناء ($_sons)', 'share': 'تعصيب (للذكر مثل حظ الأنثيين)', 'amount': (total * oneUnit * 2 * _sons).toStringAsFixed(2), 'reason': 'لكل ابن ${(total * oneUnit * 2).toStringAsFixed(2)}'});
      rows.add({'heir': 'البنات ($_daughters)', 'share': 'تعصيب مع الابن', 'amount': (total * oneUnit * _daughters).toStringAsFixed(2), 'reason': 'لكل بنت ${(total * oneUnit).toStringAsFixed(2)}'});
      used += rem;
    } else if (_sons > 0) {
      final rem = (1 - used).clamp(0.0, 1.0);
      rows.add({'heir': 'الأبناء ($_sons)', 'share': 'الباقي تعصيباً', 'amount': (total * rem).toStringAsFixed(2), 'reason': 'بالتساوي بين الذكور'});
      used += rem;
    } else if (_daughters > 0) {
      final dFrac = _daughters == 1 ? 1 / 2 : 2 / 3;
      final actual = dFrac.clamp(0.0, 1 - used);
      used += actual;
      rows.add({'heir': 'البنات ($_daughters)', 'share': _daughters == 1 ? '1/2' : '2/3', 'amount': (total * actual).toStringAsFixed(2), 'reason': _daughters == 1 ? 'فرض الواحدة المنفردة' : 'فرض الجمع الصافي'});
    }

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
                    decoration: const InputDecoration(labelText: 'قيمة التركة (مبلغ أو أفدنة بعد الديون والوصية)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: ChoiceChip(label: const Text('المتوفى: رجل'), selected: _deceasedIsMale, onSelected: (_) => setState(() => _deceasedIsMale = true))),
                      const SizedBox(width: 8),
                      Expanded(child: ChoiceChip(label: const Text('المتوفى: امرأة'), selected: !_deceasedIsMale, onSelected: (_) => setState(() => _deceasedIsMale = false))),
                    ],
                  ),
                  SwitchListTile(dense: true, title: Text(_deceasedIsMale ? 'توجد زوجة' : 'يوجد زوج'), value: _hasSpouse, onChanged: (v) => setState(() => _hasSpouse = v)),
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

// 3. Smart Notes Screen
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
              setState(() => _notes.insert(0, {'title': _titleCtrl.text.trim(), 'body': _bodyCtrl.text.trim()}));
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

// 4. Garden 31-Day Challenge & Achievements Screen
class GardenChallengeScreen extends StatefulWidget {
  const GardenChallengeScreen({super.key});

  @override
  State<GardenChallengeScreen> createState() => _GardenChallengeScreenState();
}

class _GardenChallengeScreenState extends State<GardenChallengeScreen> {
  int _trees = 0;
  int _minutes = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _trees = prefs.getInt('garden_trees_count') ?? 0;
        _minutes = prefs.getInt('study_minutes_today') ?? 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final level = (_trees ~/ 5) + 1;

    return Scaffold(
      appBar: AppBar(title: const Text('حديقتي وتحدي 31 يوماً')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('🌱 تحدي — حديقتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                      Chip(label: Text('${_trees.clamp(0, 31)} من 31')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('كل جلسة تركيز مكتملة تزرع شجرة جديدة في حديقتك!', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemCount: 31,
                    itemBuilder: (_, i) {
                      final active = i < _trees;
                      return Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? Colors.green.withOpacity(0.2)
                              : (isDark ? Colors.white10 : DarbTheme.lightBlue),
                          borderRadius: BorderRadius.circular(8),
                          border: active ? Border.all(color: Colors.green) : null,
                        ),
                        child: Text(active ? '🌳' : '${i + 1}', style: TextStyle(fontSize: active ? 16 : 11)),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(avatar: const Icon(Icons.star, color: Colors.amber, size: 16), label: Text('مستوى $level')),
                      Text('دقائق التركيز: $_minutes د', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.park, color: Colors.green),
              title: const Text('ازرع شجرة جديدة الآن'),
              subtitle: const Text('افتح مؤقت المذاكرة وأكمل جلسة 25 دقيقة'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PomodoroTimerScreen())).then((_) => _load()),
            ),
          ),
        ],
      ),
    );
  }
}
