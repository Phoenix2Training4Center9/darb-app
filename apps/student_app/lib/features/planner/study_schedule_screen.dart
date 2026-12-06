import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

class StudyScheduleScreen extends StatefulWidget {
  const StudyScheduleScreen({super.key});

  @override
  State<StudyScheduleScreen> createState() => _StudyScheduleScreenState();
}

class _StudyScheduleScreenState extends State<StudyScheduleScreen> {
  String? _mode; // null = mode selector ('all_fast' | 'one_detail' | 'all_detail' | 'manual')
  bool _byPhoto = false;
  final _subCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final List<String> _subjects = ['التربية الإسلامية', 'اللغة العربية', 'اللغة الإنجليزية'];
  int _days = 7;
  int _hoursPerDay = 3;
  bool _generating = false;
  List<dynamic> _planDays = [];

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('darb_ai_study_plan');
    if (raw != null && mounted) {
      setState(() => _planDays = jsonDecode(raw) as List);
    }
  }

  Future<void> _generatePlan() async {
    if (_subjects.isEmpty) return;
    setState(() => _generating = true);
    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken ?? '';
      final res = await http.post(
        Uri.parse('https://darb-app-five.vercel.app/api/ai'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({
          'mode': 'study_plan',
          'prompt': 'المواد: ${_subjects.join('، ')}\nعدد الأيام: $_days\nساعات يومياً: $_hoursPerDay\nملاحظة الطالب: ${_noteCtrl.text.trim()}',
        }),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final raw = (data['reply'] ?? '').toString().replaceAll('```json', '').replaceAll('```', '').trim();
      final parsed = jsonDecode(raw) as Map<String, dynamic>;
      final days = (parsed['days'] as List?) ?? [];
      final p = await SharedPreferences.getInstance();
      await p.setString('darb_ai_study_plan', jsonEncode(days));
      if (mounted) setState(() => _planDays = days);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إنشاء الجدول، تأكد من الإنترنت.')));
      }
    }
    if (mounted) setState(() => _generating = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(_mode == null ? 'جدول جديد' : 'كل موادي — بسرعة'),
        leading: _mode != null ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _mode = null)) : null,
      ),
      body: _planDays.isNotEmpty && _mode == null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('جدولك الذكي الحالي', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    TextButton(onPressed: () => setState(() => _mode = 'all_fast'), child: const Text('جدول جديد +')),
                  ],
                ),
                ..._planDays.map((d) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((d['day'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: DarbTheme.primaryBlue)),
                        const SizedBox(height: 6),
                        ...((d['tasks'] as List?) ?? []).map((t) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text('• ${t['subject']}: ${t['topic']} (${t['minutes']} دقيقة)'),
                        )),
                      ],
                    ),
                  ),
                )),
              ],
            )
          : _mode == null
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('الجدول ده لإيه؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 12),
                    _modeCard('all_fast', Icons.bolt_rounded, Colors.amber, 'كل موادي — بسرعة', 'اكتب أسماء موادك، وحدد أيامك. الذكاء يوزعها.'),
                    _modeCard('one_detail', Icons.menu_book_rounded, DarbTheme.primaryBlue, 'مادة واحدة بالتفصيل', 'اكتب دروس المادة بأسمائها، وحدد كل وحدة وباب.'),
                    _modeCard('all_detail', Icons.folder_copy_rounded, const Color(0xFF00897B), 'كل موادي بالتفصيل', 'كل مادة ودروسها بأسمائها — أدق جدول ممكن تطلعه.'),
                    _modeCard('manual', Icons.edit_rounded, const Color(0xFFD97706), 'أكتبه بنفسي', 'جدول فاضي بعدد الأيام اللي تحبه، تكتب فيه براحتك.'),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: DarbTheme.primaryBlue.withValues(alpha: isDark ? 0.2 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text('اكتب أسماء موادك بس، وحدد عدد الأيام وساعاتك. الذكاء هو اللي هيقسم المواضيع.', style: TextStyle(fontSize: 13)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('اكتب موادك')),
                            selected: !_byPhoto,
                            onSelected: (_) => setState(() => _byPhoto = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('صوّر الفهرس')),
                            selected: _byPhoto,
                            onSelected: (_) => setState(() => _byPhoto = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _subCtrl,
                            decoration: const InputDecoration(hintText: 'اسم المادة (مثال: الفيزياء)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (_subCtrl.text.trim().isNotEmpty) {
                              setState(() { _subjects.add(_subCtrl.text.trim()); _subCtrl.clear(); });
                            }
                          },
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _subjects.map((s) => Chip(
                        label: Text(s),
                        onDeleted: () => setState(() => _subjects.remove(s)),
                      )).toList(),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            _stepper('عدد أيام المذاكرة', _days, (v) => setState(() => _days = v.clamp(1, 30))),
                            const Divider(),
                            _stepper('ساعات المذاكرة في اليوم', _hoursPerDay, (v) => setState(() => _hoursPerDay = v.clamp(1, 14))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _noteCtrl,
                      decoration: const InputDecoration(hintText: 'ملاحظة للذكاء (اختياري): مثلاً السبت عندي دروس فمراجعة خفيفة بس'),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _generating ? null : _generatePlan,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(_generating ? 'جاري تصميم الجدول...' : 'اعمل الجدول بالذكاء'),
                    ),
                  ],
                ),
    );
  }

  Widget _modeCard(String id, IconData icon, Color c, String title, String sub) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: c),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_left_rounded),
        onTap: () => setState(() => _mode = id),
      ),
    );
  }

  Widget _stepper(String lbl, int val, void Function(int) onChange) {
    return Row(
      children: [
        Expanded(child: Text(lbl, style: const TextStyle(fontWeight: FontWeight.w700))),
        IconButton(onPressed: () => onChange(val - 1), icon: const Icon(Icons.remove_circle_outline)),
        Text('$val', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        IconButton(onPressed: () => onChange(val + 1), icon: const Icon(Icons.add_circle_outline)),
      ],
    );
  }
}
