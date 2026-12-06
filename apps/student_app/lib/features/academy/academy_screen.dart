import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';
import '../../core/widgets/formatted_ai_view.dart';
import '../ai_tutor/ai_tutor_screen.dart';
import '../flashcards/flashcards_screen.dart';

class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key});

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  List<Map<String, dynamic>> _subjects = [];
  Map<String, double> _progressMap = {}; // subjectId -> 0.0..1.0
  bool _loading = true;
  String? _error;
  String _selectedSlug = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() { _loading = true; _error = null; });
    final prefs = await SharedPreferences.getInstance();
    try {
      final client = Supabase.instance.client;
      final data = await client
          .from('subjects')
          .select('id, name_ar, name_en, sort_order, academic_tracks(slug, name_ar)')
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      _subjects = List<Map<String, dynamic>>.from(data);
      await prefs.setString('darb_subjects_cache', jsonEncode(_subjects));

      // Compute real 0% -> 100% progress per subject
      final allLessons = await client.from('lessons').select('id, units(subject_id)').eq('is_published', true);
      final totalBySub = <String, int>{};
      for (final l in allLessons) {
        final sid = l['units']?['subject_id']?.toString();
        if (sid != null) totalBySub[sid] = (totalBySub[sid] ?? 0) + 1;
      }
      final doneBySub = <String, int>{};
      final uid = client.auth.currentUser?.id;
      if (uid != null) {
        final prog = await client.from('lesson_progress').select('subject_id, lesson_id').eq('student_id', uid);
        for (final p in prog) {
          final sid = p['subject_id']?.toString();
          if (sid != null) doneBySub[sid] = (doneBySub[sid] ?? 0) + 1;
        }
      }
      final map = <String, double>{};
      for (final s in _subjects) {
        final sid = s['id'].toString();
        final tot = totalBySub[sid] ?? 0;
        final done = doneBySub[sid] ?? 0;
        map[sid] = tot == 0 ? 0.0 : (done / tot).clamp(0.0, 1.0);
      }
      _progressMap = map;
      await prefs.setString('darb_progress_cache', jsonEncode(map));
    } catch (_) {
      final cached = prefs.getString('darb_subjects_cache');
      if (cached != null) _subjects = List<Map<String, dynamic>>.from(jsonDecode(cached) as List);
      final pCached = prefs.getString('darb_progress_cache');
      if (pCached != null) {
        _progressMap = (jsonDecode(pCached) as Map).map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
      }
      if (_subjects.isEmpty) _error = 'تعذر جلب المواد من الخادم.';
    }
    if (mounted) setState(() => _loading = false);
  }

  (IconData, Color) _styleForSubject(String name) {
    if (name.contains('إسلامية') || name.contains('دراسات')) return (Icons.mosque_rounded, const Color(0xFF00897B));
    if (name.contains('عربية')) return (Icons.menu_book_rounded, const Color(0xFFD84315));
    if (name.contains('إنجليزي') || name.contains('أدب')) return (Icons.translate_rounded, const Color(0xFF5E35B1));
    if (name.contains('فيزياء')) return (Icons.bolt_rounded, const Color(0xFF6A1B9A));
    if (name.contains('كيمياء')) return (Icons.science_rounded, const Color(0xFFF9A825));
    if (name.contains('أحياء')) return (Icons.biotech_rounded, const Color(0xFF2E7D32));
    if (name.contains('رياضيات')) return (Icons.functions_rounded, const Color(0xFF1565C0));
    if (name.contains('جغرافيا')) return (Icons.public_rounded, const Color(0xFF00838F));
    if (name.contains('تاريخ')) return (Icons.account_balance_rounded, const Color(0xFF6D4C41));
    return (Icons.auto_stories_rounded, DarbTheme.primaryBlue);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadSubjects, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }

    final filtered = _subjects.where((s) {
      final slug = s['academic_tracks']?['slug']?.toString() ?? 'common';
      if (_selectedSlug != 'all' && slug != _selectedSlug) return false;
      if (_searchQuery.trim().isNotEmpty && !s['name_ar'].toString().contains(_searchQuery.trim())) return false;
      return true;
    }).toList();

    final width = MediaQuery.of(context).size.width;
    final cols = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

    return RefreshIndicator(
      onRefresh: _loadSubjects,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث عن مادة في المنهج...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ('all', 'كل المواد'),
                ('common', 'الأساسية'),
                ('scientific', 'العلمي'),
                ('literary', 'الأدبي'),
              ].map((t) {
                final active = _selectedSlug == t.$1;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(t.$2),
                    selected: active,
                    selectedColor: DarbTheme.primaryBlue,
                    labelStyle: TextStyle(color: active ? Colors.white : null, fontWeight: FontWeight.w700),
                    onSelected: (_) => setState(() => _selectedSlug = t.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.02,
            ),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) {
              final s = filtered[i];
              final sid = s['id'].toString();
              final name = s['name_ar'].toString();
              final trackLabel = s['academic_tracks']?['name_ar']?.toString() ?? 'الشهادة';
              final (icon, color) = _styleForSubject(name);
              final pct = _progressMap[sid] ?? 0.0;
              final pctInt = (pct * 100).round();

              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubjectDetailScreen(subjectId: sid, subjectName: name, accentColor: color),
                    ),
                  );
                  _loadSubjects();
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? DarbTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? const Color(0xFF284768) : const Color(0xFFD9E7F4)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
                            child: Icon(icon, color: Colors.white, size: 22),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('الشهادة', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color)),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(trackLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF5F778E))),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 6,
                                backgroundColor: color.withValues(alpha: 0.15),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text('$pctInt%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SubjectDetailScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final Color accentColor;
  const SubjectDetailScreen({super.key, required this.subjectId, required this.subjectName, required this.accentColor});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<Map<String, dynamic>> _units = [];
  List<Map<String, dynamic>> _lessons = [];
  List<Map<String, dynamic>> _dictTerms = [];
  Set<String> _completedIds = {};
  bool _loading = true;
  String _selectedDictUnit = 'الكل';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    try {
      final client = Supabase.instance.client;
      final uRes = await client.from('units').select('id, title_ar, sort_order').eq('subject_id', widget.subjectId).eq('is_published', true).order('sort_order');
      _units = List<Map<String, dynamic>>.from(uRes);
      final uIds = _units.map((e) => e['id'].toString()).toList();
      if (uIds.isNotEmpty) {
        final lRes = await client.from('lessons').select('id, unit_id, title_ar, summary_md, content_md').inFilter('unit_id', uIds).eq('is_published', true);
        _lessons = List<Map<String, dynamic>>.from(lRes);
      }
      final dRes = await client.from('dictionary_terms').select('id, unit_title, term, meaning, example').eq('subject_id', widget.subjectId).eq('is_public', true).order('sort_order');
      _dictTerms = List<Map<String, dynamic>>.from(dRes);

      final uid = client.auth.currentUser?.id;
      if (uid != null) {
        final pRes = await client.from('lesson_progress').select('lesson_id').eq('student_id', uid).eq('subject_id', widget.subjectId);
        _completedIds = pRes.map((e) => e['lesson_id'].toString()).toSet();
      }
      await prefs.setString('darb_sub_cache_${widget.subjectId}', jsonEncode({'u': _units, 'l': _lessons, 'd': _dictTerms}));
    } catch (_) {
      final raw = prefs.getString('darb_sub_cache_${widget.subjectId}');
      if (raw != null) {
        final m = jsonDecode(raw) as Map;
        _units = List<Map<String, dynamic>>.from(m['u'] as List);
        _lessons = List<Map<String, dynamic>>.from(m['l'] as List);
        _dictTerms = List<Map<String, dynamic>>.from(m['d'] as List);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final dictUnits = <String>{'الكل', ..._dictTerms.map((e) => e['unit_title'].toString())}.toList();
    final filteredDict = _selectedDictUnit == 'الكل'
        ? _dictTerms
        : _dictTerms.where((e) => e['unit_title'].toString() == _selectedDictUnit).toList();

    // Group dictionary by unit_title
    final groupedDict = <String, List<Map<String, dynamic>>>{};
    for (final d in filteredDict) {
      final u = d['unit_title'].toString();
      groupedDict.putIfAbsent(u, () => []).add(d);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName),
        bottom: TabBar(
          controller: _tabs,
          labelColor: widget.accentColor,
          indicatorColor: widget.accentColor,
          tabs: const [
            Tab(text: 'الدروس'),
            Tab(text: 'القاموس'),
            Tab(text: 'البطاقات'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [
                // Tab 1: Units & Lessons
                ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _units.length,
                  itemBuilder: (ctx, i) {
                    final u = _units[i];
                    final uLessons = _lessons.where((l) => l['unit_id'] == u['id']).toList();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ExpansionTile(
                        initiallyExpanded: i == 0,
                        title: Text(u['title_ar'].toString(), style: TextStyle(fontWeight: FontWeight.w800, color: widget.accentColor)),
                        subtitle: Text('${uLessons.length} دروس'),
                        children: uLessons.map((l) {
                          final lid = l['id'].toString();
                          final done = _completedIds.contains(lid);
                          return ListTile(
                            leading: Icon(done ? Icons.check_circle_rounded : Icons.menu_book_rounded, color: done ? Colors.green : widget.accentColor),
                            title: Text(l['title_ar'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                            trailing: const Icon(Icons.chevron_left_rounded),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LessonReaderScreen(
                                    subjectId: widget.subjectId,
                                    subjectName: widget.subjectName,
                                    lesson: l,
                                    accentColor: widget.accentColor,
                                    isCompleted: done,
                                  ),
                                ),
                              );
                              _load();
                            },
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
                // Tab 2: Dictionary grouped by Unit
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: dictUnits.map((u) {
                          final active = _selectedDictUnit == u;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: Text(u),
                              selected: active,
                              selectedColor: widget.accentColor,
                              labelStyle: TextStyle(color: active ? Colors.white : null, fontWeight: FontWeight.w700),
                              onSelected: (_) => setState(() => _selectedDictUnit = u),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (groupedDict.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.all(30), child: Text('لا توجد مفردات مضافة في القاموس لهذه المادة بعد.'))),
                    ...groupedDict.entries.map((entry) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6, bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: widget.accentColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border(right: BorderSide(color: widget.accentColor, width: 4)),
                          ),
                          child: Text('${entry.key} (${entry.value.length})', style: TextStyle(fontWeight: FontWeight.w900, color: widget.accentColor)),
                        ),
                        ...entry.value.map((d) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d['term'].toString(), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: widget.accentColor)),
                                const SizedBox(height: 4),
                                Text(d['meaning'].toString(), style: const TextStyle(height: 1.6)),
                                if ((d['example'] ?? '').toString().trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text('مثال/شاهد: ${d['example']}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF5F778E), fontWeight: FontWeight.w600)),
                                ],
                              ],
                            ),
                          ),
                        )),
                      ],
                    )),
                  ],
                ),
                // Tab 3: Flashcards Launch
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.style_rounded, size: 64, color: widget.accentColor),
                        const SizedBox(height: 12),
                        Text('بطاقات ${widget.subjectName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        const Text('راجع المفاهيم والتعريفات والأحكام بالبطاقات الذكية مفروزة حسب الوحدات.', textAlign: TextAlign.center),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: widget.accentColor),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => FlashcardsScreen(subjectId: widget.subjectId, subjectName: widget.subjectName)),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('فتح مكتبة البطاقات'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class LessonReaderScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final Map<String, dynamic> lesson;
  final Color accentColor;
  final bool isCompleted;
  const LessonReaderScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.lesson,
    required this.accentColor,
    required this.isCompleted,
  });

  @override
  State<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends State<LessonReaderScreen> {
  late bool _done;
  final _answerCtrl = TextEditingController();
  bool _grading = false;
  Map<String, dynamic>? _gradeResult;

  @override
  void initState() {
    super.initState();
    _done = widget.isCompleted;
  }

  Future<void> _toggleComplete() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    final lid = widget.lesson['id'].toString();
    setState(() => _done = !_done);
    try {
      if (_done) {
        await Supabase.instance.client.from('lesson_progress').upsert({
          'student_id': uid,
          'lesson_id': lid,
          'subject_id': widget.subjectId,
        });
      } else {
        await Supabase.instance.client.from('lesson_progress').delete().eq('student_id', uid).eq('lesson_id', lid);
      }
    } catch (_) {}
  }

  Future<void> _gradePractice() async {
    final ans = _answerCtrl.text.trim();
    if (ans.isEmpty) return;
    setState(() { _grading = true; _gradeResult = null; });
    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      final res = await http.post(
        Uri.parse('https://darb-app-five.vercel.app/api/ai'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer ${token ?? ""}'},
        body: jsonEncode({
          'mode': 'grade_exercise',
          'subject': widget.subjectName,
          'prompt': 'الدرس: ${widget.lesson['title_ar']}\nملخص المنهج: ${widget.lesson['summary_md'] ?? ''}\nإجابة الطالب على تدريب نهاية الدرس:\n$ans',
        }),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rawReply = (data['reply'] ?? '').toString().replaceAll('```json', '').replaceAll('```', '').trim();
      setState(() => _gradeResult = jsonDecode(rawReply) as Map<String, dynamic>);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر التصحيح حالياً، تأكد من تسجيل الدخول والإنترنت.')));
    }
    if (mounted) setState(() => _grading = false);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.lesson['title_ar'].toString();
    final summary = (widget.lesson['summary_md'] ?? '').toString();
    final content = (widget.lesson['content_md'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: Icon(_done ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded, color: _done ? Colors.green : null),
            tooltip: 'تحديد كمكتمل',
            onPressed: _toggleComplete,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AiTutorScreen(
              subjectName: widget.subjectName,
              initialPrompt: 'اشرح لي درس "$title" في مادة ${widget.subjectName} بالتفصيل وفق المنهج السوداني.',
            ),
          ),
        ),
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text('اسأل عن الدرس'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
        children: [
          if (summary.trim().isNotEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: widget.accentColor.withValues(alpha: 0.25)),
              ),
              child: FormattedAiView(content: '### خلاصة الدرس\n$summary', accentColor: widget.accentColor, showCopyButton: false),
            ),
          FormattedAiView(content: content.isEmpty ? summary : content, accentColor: widget.accentColor),
          const SizedBox(height: 18),
          // End-of-lesson single vertical practice card with AI grading (1000183027-29)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.fact_check_rounded, color: widget.accentColor),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('تدريب نهاية الدرس الشامل (تصحيح ذكي)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('لخّص أهم نقاط "$title" أو أجب عن أسئلة الدرس هنا، وسيقوم أستاذك بتصحيح إجابتك وتوضيح موضع الخطأ والصواب:', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _answerCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(hintText: 'اكتب إجابتك هنا (١... ٢... ٣...)'),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: widget.accentColor),
                    onPressed: _grading ? null : _gradePractice,
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: Text(_grading ? 'جاري التصحيح بالذكاء...' : 'صحّح إجابتي الآن'),
                  ),
                  if (_gradeResult != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF3FB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('النتيجة: ${_gradeResult!['score'] ?? 0}%', style: const TextStyle(fontWeight: FontWeight.w900, color: DarbTheme.primaryBlue, fontSize: 15)),
                          const SizedBox(height: 6),
                          Text('التقييم: ${_gradeResult!['feedback'] ?? ''}', style: const TextStyle(color: DarbTheme.textDark)),
                          const SizedBox(height: 6),
                          Text('الإجابة الصحيحة: ${_gradeResult!['correct_answer'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1B8A5A))),
                          if ((_gradeResult!['why'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('لماذا؟ ${_gradeResult!['why']}', style: const TextStyle(fontSize: 12.5, color: DarbTheme.deepBlue)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: _done ? Colors.green : DarbTheme.primaryBlue),
            onPressed: _toggleComplete,
            icon: Icon(_done ? Icons.check_circle : Icons.check_rounded),
            label: Text(_done ? 'تم إتمام هذا الدرس ✓' : 'تحديد الدرس كمكتمل'),
          ),
        ],
      ),
    );
  }
}
