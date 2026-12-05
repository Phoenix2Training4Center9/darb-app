import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/offline/local_db.dart';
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
  List<Map<String, dynamic>> _lessonHits = [];
  bool _loading = true;
  String? _error;
  String _selectedSlug = 'all';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubjects() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await Supabase.instance.client
          .from('subjects')
          .select('id, name_ar, name_en, sort_order, academic_tracks(slug, name_ar)')
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      setState(() => _subjects = List<Map<String, dynamic>>.from(data));
    } catch (_) {
      setState(() => _error = 'تعذر جلب المواد من الخادم. يمكنك مراجعة الدروس المحفوظة في القائمة الجانبية.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _searchLessons(String q) async {
    final trimmed = q.trim();
    if (trimmed.length < 2) {
      if (mounted) setState(() => _lessonHits = []);
      return;
    }
    try {
      final data = await Supabase.instance.client
          .from('lessons')
          .select('id, title_ar, content_md, summary_md, units(subject_id, subjects(name_ar))')
          .ilike('title_ar', '%$trimmed%')
          .limit(12);
      if (mounted) setState(() => _lessonHits = List<Map<String, dynamic>>.from(data));
    } catch (_) {}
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
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _loadSubjects, child: const Text('إعادة المحاولة')),
            ],
          ),
        ),
      );
    }

    final q = _searchCtrl.text.trim();
    final filtered = _subjects.where((s) {
      final slug = (s['academic_tracks'] as Map?)?['slug']?.toString() ?? '';
      final matchCat = _selectedSlug == 'all' || slug == _selectedSlug;
      final matchQ = q.isEmpty || (s['name_ar']?.toString() ?? '').contains(q);
      return matchCat && matchQ;
    }).toList();

    final cats = [
      {'slug': 'all', 'label': 'كل المواد'},
      {'slug': 'grade-12-core', 'label': 'الأساسية'},
      {'slug': 'grade-12-scientific', 'label': 'العلمي'},
      {'slug': 'grade-12-literary', 'label': 'الأدبي'},
    ];

    return RefreshIndicator(
      onRefresh: _loadSubjects,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) {
              setState(() {});
              _searchLessons(v);
            },
            decoration: InputDecoration(
              hintText: 'ابحث عن مادة أو درس في المنهج...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: q.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _lessonHits = []);
                      },
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: cats.map((c) {
                final sel = _selectedSlug == c['slug'];
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(c['label']!),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedSlug = c['slug']!),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_lessonHits.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('نتائج الدروس:', style: TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
            const SizedBox(height: 6),
            ..._lessonHits.map((l) {
              final subName = (l['units']?['subjects']?['name_ar'])?.toString() ?? '';
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.article_rounded, color: DarbTheme.primaryBlue),
                  title: Text(l['title_ar']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(subName),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LessonReaderScreen(
                        lessonId: l['id'].toString(),
                        subjectName: subName,
                        title: l['title_ar']?.toString() ?? '',
                        content: l['content_md']?.toString() ?? '',
                        summary: l['summary_md']?.toString() ?? '',
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (_, idx) {
              final sub = filtered[idx];
              final name = sub['name_ar']?.toString() ?? '';
              final (icon, color) = _styleForSubject(name);
              final trackLabel = (sub['academic_tracks'] as Map?)?['name_ar']?.toString() ?? 'الشهادة السودانية';
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SubjectUnitsScreen(
                      subjectId: sub['id'].toString(),
                      subjectName: name,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF132940) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                            child: Icon(icon, color: Colors.white, size: 24),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                            child: Text('الشهادة', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: color)),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                      const SizedBox(height: 3),
                      Text(trackLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: 0.15, minHeight: 5, backgroundColor: color.withValues(alpha: 0.14), valueColor: AlwaysStoppedAnimation(color)),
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

class SubjectUnitsScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const SubjectUnitsScreen({super.key, required this.subjectId, required this.subjectName});

  @override
  State<SubjectUnitsScreen> createState() => _SubjectUnitsScreenState();
}

class _SubjectUnitsScreenState extends State<SubjectUnitsScreen> {
  List<Map<String, dynamic>> _units = [];
  Set<String> _completedLessonIds = {};
  bool _loading = true;

  String get _prefsKey => 'completed_lessons_${widget.subjectId}';

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIds = prefs.getStringList(_prefsKey) ?? [];
      final data = await Supabase.instance.client
          .from('units')
          .select('id, title_ar, lessons(id, title_ar, content_md, summary_md, is_published, lesson_resources(id, title_ar, resource_type, external_url))')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('sort_order', ascending: true);
      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(data);
          _completedLessonIds = savedIds.toSet();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleLessonCompleted(String lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_completedLessonIds.contains(lessonId)) {
        _completedLessonIds.remove(lessonId);
      } else {
        _completedLessonIds.add(lessonId);
      }
    });
    await prefs.setStringList(_prefsKey, _completedLessonIds.toList());
  }

  List<Map<String, dynamic>> _publishedLessons(Map<String, dynamic> unit) {
    return List<Map<String, dynamic>>.from(unit['lessons'] ?? [])
        .where((l) => l['is_published'] == true)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allLessons = _units.expand(_publishedLessons).toList();
    final totalLessons = allLessons.length;
    final completedCount = allLessons.where((l) => _completedLessonIds.contains(l['id'].toString())).length;
    final progress = totalLessons == 0 ? 0.0 : completedCount / totalLessons;
    final percent = (progress * 100).round();

    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName)),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: DarbTheme.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('اسأل عن المادة', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text('اسأل عن ${widget.subjectName}')),
              body: AiTutorScreen(subjectName: widget.subjectName),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadUnits,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                children: [
                  // Hero Progress Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [DarbTheme.primaryBlue, DarbTheme.deepBlue],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: DarbTheme.primaryBlue.withOpacity(0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.menu_book_rounded, color: DarbTheme.primaryBlue, size: 30),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.subjectName,
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text('الصف الثالث الثانوي', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('تقدمك في المادة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            Text('$completedCount من $totalLessons', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _heroStatChip(Icons.folder_outlined, '${_units.length} أبواب'),
                            const SizedBox(width: 8),
                            _heroStatChip(Icons.menu_book_outlined, '$totalLessons دروس'),
                            const SizedBox(width: 8),
                            _heroStatChip(Icons.trending_up, '$percent%'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Flashcards Card
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : DarbTheme.lightBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.style_rounded, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                      ),
                      title: Text(
                        'البطاقات',
                        style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : DarbTheme.deepBlue),
                      ),
                      subtitle: const Text('مساحة حفظ البطاقات والمراجعة المتباعدة'),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: Text('البطاقات — ${widget.subjectName}')),
                            body: const FlashcardsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Offline Save + Podcast Row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _downloadAllOffline,
                          icon: const Icon(Icons.download_for_offline_rounded, size: 18),
                          label: const Text('حفظ المادة للأوفلاين', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: DarbTheme.deepBlue),
                          onPressed: _openPodcastPlayer,
                          icon: const Icon(Icons.headphones_rounded, size: 18),
                          label: const Text('وضع البودكاست', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Info Banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2B2412) : const Color(0xFFFFF8E6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? const Color(0xFF6B5620) : const Color(0xFFF3D58D),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: isDark ? const Color(0xFFF5C451) : const Color(0xFFB7791F)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'جميع الدروس قابلة للتحديث والتحسين المستمر',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? const Color(0xFFF5D076) : const Color(0xFF8C5A12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Learning Path Header
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : DarbTheme.lightBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.route_rounded, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مسار التعلّم',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : DarbTheme.deepBlue,
                              ),
                            ),
                            const Text(
                              'ابدأ من الدرس الأول، ويمكنك فتح أي درس آخر للاطلاع.',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_units.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('لا توجد وحدات أو دروس منشورة في هذه المادة بعد.')),
                      ),
                    )
                  else
                    ...List.generate(_units.length, (i) {
                      final u = _units[i];
                      final lessons = _publishedLessons(u);
                      final unitDone = lessons.where((l) => _completedLessonIds.contains(l['id'].toString())).length;
                      final unitProgress = lessons.isEmpty ? 0.0 : unitDone / lessons.length;
                      final unitPct = (unitProgress * 100).round();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        child: ExpansionTile(
                          initiallyExpanded: i == 0,
                          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          leading: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : DarbTheme.lightBlue,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue,
                              ),
                            ),
                          ),
                          title: Text(
                            u['title_ar'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDark ? Colors.white : DarbTheme.deepBlue,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${lessons.length} دروس • $unitDone مكتمل', style: const TextStyle(fontSize: 12)),
                                  Text('$unitPct%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: unitProgress,
                                  minHeight: 5,
                                  backgroundColor: isDark ? Colors.white12 : DarbTheme.lightBlue,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    unitPct == 100 ? Colors.green : (isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          children: lessons.isEmpty
                              ? [const ListTile(title: Text('لا توجد دروس منشورة في هذه الوحدة بعد.'))]
                              : lessons.map((l) {
                                  final lid = l['id'].toString();
                                  final isDone = _completedLessonIds.contains(lid);
                                  final resources = List<Map<String, dynamic>>.from(l['lesson_resources'] ?? []);
                                  return Container(
                                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                                    decoration: BoxDecoration(
                                      color: isDark ? DarbTheme.darkBg.withOpacity(0.6) : DarbTheme.lightBlue.withOpacity(0.45),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDone
                                            ? Colors.green.withOpacity(0.5)
                                            : (isDark ? Colors.white12 : DarbTheme.primaryBlue.withOpacity(0.18)),
                                      ),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isDone
                                            ? Colors.green.withOpacity(0.15)
                                            : (isDark ? DarbTheme.primaryBlue.withOpacity(0.25) : Colors.white),
                                        child: Icon(
                                          isDone ? Icons.check_circle : Icons.menu_book_rounded,
                                          color: isDone ? Colors.green : (isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                                        ),
                                      ),
                                      title: Text(l['title_ar'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                      subtitle: resources.isNotEmpty
                                          ? Text('${resources.length} مرفق PDF', style: const TextStyle(fontSize: 12))
                                          : ((l['summary_md'] ?? '').toString().isNotEmpty
                                              ? Text(
                                                  l['summary_md'].toString(),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 12),
                                                )
                                              : null),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: isDone ? 'إلغاء الإكمال' : 'تحديد كمكتمل',
                                            icon: Icon(
                                              isDone ? Icons.check_box : Icons.check_box_outline_blank,
                                              color: isDone ? Colors.green : Colors.grey,
                                            ),
                                            onPressed: () => _toggleLessonCompleted(lid),
                                          ),
                                          IconButton(
                                            tooltip: 'حفظ دون إنترنت',
                                            icon: Icon(
                                              Icons.download_for_offline_outlined,
                                              color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue,
                                            ),
                                            onPressed: () async {
                                              await LocalDb.saveLessonOffline(
                                                id: lid,
                                                subjectName: widget.subjectName,
                                                titleAr: l['title_ar'] ?? '',
                                                contentMd: l['content_md'] ?? '',
                                                summaryMd: l['summary_md'] ?? '',
                                              );
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('تم حفظ الدرس للمذاكرة دون إنترنت')),
                                                );
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                      onTap: () async {
                                        final changed = await Navigator.of(context).push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) => LessonReaderScreen(
                                              lessonId: lid,
                                              subjectName: widget.subjectName,
                                              title: l['title_ar'] ?? '',
                                              content: l['content_md'] ?? '',
                                              summary: l['summary_md'] ?? '',
                                              resources: resources,
                                              isCompleted: isDone,
                                              onToggleComplete: () => _toggleLessonCompleted(lid),
                                            ),
                                          ),
                                        );
                                        if (changed == true && mounted) setState(() {});
                                      },
                                    ),
                                  );
                                }).toList(),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }

  Future<void> _downloadAllOffline() async {
    int count = 0;
    for (final u in _units) {
      final lessons = List<Map<String, dynamic>>.from(u['lessons'] ?? []);
      for (final l in lessons) {
        await LocalDb.saveLessonOffline(
          id: l['id'].toString(),
          subjectName: widget.subjectName,
          titleAr: l['title_ar']?.toString() ?? '',
          contentMd: l['content_md']?.toString() ?? '',
          summaryMd: l['summary_md']?.toString() ?? '',
        );
        count++;
      }
    }
    try {
      final mcqs = await Supabase.instance.client
          .from('questions')
          .select('id, stem_ar, difficulty, question_options(id, label, option_text_ar, sort_order)')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true);
      final formatted = List<Map<String, dynamic>>.from(mcqs).map((q) => {
            'id': q['id'],
            'question_text': q['stem_ar'],
            'options': q['question_options'] ?? [],
            'difficulty': q['difficulty'] ?? 'medium',
          }).toList();
      await LocalDb.saveMcqsOffline(widget.subjectId, formatted);
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ $count درساً وأسئلة المادة للعمل بدون إنترنت بنجاح')),
      );
    }
  }

  void _openPodcastPlayer() {
    final allLessons = <Map<String, dynamic>>[];
    for (final u in _units) {
      allLessons.addAll(List<Map<String, dynamic>>.from(u['lessons'] ?? []));
    }
    if (allLessons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد دروس متاحة للاستماع بعد')));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _SubjectPodcastScreen(subjectName: widget.subjectName, lessons: allLessons),
      ),
    );
  }

  Widget _heroStatChip(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LessonReaderScreen extends StatefulWidget {
  final String lessonId;
  final String subjectName;
  final String title;
  final String content;
  final String summary;
  final List<Map<String, dynamic>> resources;
  final bool isCompleted;
  final Future<void> Function()? onToggleComplete;

  const LessonReaderScreen({
    super.key,
    required this.lessonId,
    required this.subjectName,
    required this.title,
    required this.content,
    required this.summary,
    this.resources = const [],
    this.isCompleted = false,
    this.onToggleComplete,
  });

  @override
  State<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends State<LessonReaderScreen> {
  late bool _completed;
  final ScrollController _scrollCtrl = ScrollController();
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;
  bool _maleVoice = true;
  double _rate = 0.46;
  List<Map<String, String>> _arVoices = [];

  @override
  void initState() {
    super.initState();
    _completed = widget.isCompleted;
    _initTts();
    _saveLastLesson();
    _restoreScroll();
    _scrollCtrl.addListener(_saveScroll);
  }

  Future<void> _restoreScroll() async {
    final p = await SharedPreferences.getInstance();
    final offset = p.getDouble('darb_scroll_${widget.lessonId}') ?? 0;
    if (offset > 0 && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(offset.clamp(0, _scrollCtrl.position.maxScrollExtent));
      });
    }
  }

  Future<void> _saveScroll() async {
    if (!_scrollCtrl.hasClients) return;
    final p = await SharedPreferences.getInstance();
    await p.setDouble('darb_scroll_${widget.lessonId}', _scrollCtrl.offset);
  }

  Future<void> _saveLastLesson() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_lesson_title', widget.title);
    await prefs.setString('last_lesson_subject', widget.subjectName);
    await prefs.setString('last_lesson_id', widget.lessonId);
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('ar-SA');
    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        _arVoices = raw
            .whereType<Map>()
            .map((v) => v.map((k, val) => MapEntry(k.toString(), val.toString())))
            .where((v) => (v['locale'] ?? '').toLowerCase().startsWith('ar'))
            .toList();
      }
    } catch (_) {}
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
  }

  Future<void> _applyVoiceSettings() async {
    await _tts.setLanguage('ar-SA');
    await _tts.setSpeechRate(_rate);
    await _tts.setPitch(_maleVoice ? 0.88 : 1.08);
    if (_arVoices.isNotEmpty) {
      final match = _arVoices.firstWhere(
        (v) {
          final n = (v['name'] ?? '').toLowerCase();
          return _maleVoice
              ? (n.contains('male') || n.contains('ard') || n.contains('arc') || n.contains('m'))
              : (n.contains('female') || n.contains('ara') || n.contains('arb') || n.contains('f'));
        },
        orElse: () => _maleVoice ? _arVoices.last : _arVoices.first,
      );
      await _tts.setVoice({'name': match['name'] ?? '', 'locale': match['locale'] ?? 'ar-SA'});
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _toggleSpeak() async {
    if (_speaking) {
      await _tts.stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    final raw = '${widget.title}. ${widget.content} ${widget.summary}';
    final clean = raw
        .replaceAll('ﷺ', 'صلى الله عليه وسلم')
        .replaceAll(RegExp(r'[•{}\[\]*_#()]'), ' ، ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.isEmpty) return;
    await _applyVoiceSettings();
    setState(() => _speaking = true);
    await _tts.speak(clean);
  }

  Future<void> _switchGender(bool male) async {
    setState(() => _maleVoice = male);
    if (_speaking) {
      await _tts.stop();
      await _toggleSpeak();
    }
  }

  Future<void> _cycleRate() async {
    setState(() => _rate = _rate < 0.5 ? 0.56 : 0.46);
    if (_speaking) {
      await _tts.stop();
      await _toggleSpeak();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'اسأل عن الدرس',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text('اسأل عن ${widget.subjectName}')),
                  body: AiTutorScreen(subjectName: widget.subjectName),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'حفظ دون إنترنت',
            icon: const Icon(Icons.download_for_offline_outlined),
            onPressed: () async {
              await LocalDb.saveLessonOffline(
                id: widget.lessonId,
                subjectName: widget.subjectName,
                titleAr: widget.title,
                contentMd: widget.content,
                summaryMd: widget.summary,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حفظ الدرس في المحفوظات')),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            widget.subjectName,
            style: TextStyle(
              color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : DarbTheme.deepBlue,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? DarbTheme.darkCard : DarbTheme.lightBlue,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white12 : DarbTheme.primaryBlue.withOpacity(0.25),
              ),
            ),
            child: Row(
              children: [
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: _speaking ? Colors.redAccent : DarbTheme.primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(_speaking ? Icons.stop_rounded : Icons.volume_up_rounded),
                  onPressed: _toggleSpeak,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _speaking ? 'جاري قراءة الشرح...' : 'استمع للشرح صوتياً',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : DarbTheme.deepBlue,
                        ),
                      ),
                      Text(
                        _speaking ? 'اضغط إيقاف عند الانتهاء' : 'قراءة صوتية للدرس والملخص',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('رجل', style: TextStyle(fontSize: 11))),
                    ButtonSegment(value: false, label: Text('بنت', style: TextStyle(fontSize: 11))),
                  ],
                  selected: {_maleVoice},
                  onSelectionChanged: (s) => _switchGender(s.first),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: _cycleRate,
                  child: Text(
                    _rate < 0.5 ? '1.0x' : '1.25x',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                widget.content.isEmpty ? 'لم يُضف نص الشرح بعد.' : widget.content,
                style: const TextStyle(fontSize: 15, height: 1.7),
              ),
            ),
          ),
          if (widget.summary.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? DarbTheme.primaryBlue.withOpacity(0.18) : DarbTheme.lightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ملخص الدرس',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? DarbTheme.darkAccent : DarbTheme.deepBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(widget.summary, style: const TextStyle(fontSize: 14, height: 1.6)),
                ],
              ),
            ),
          ],
          if (widget.resources.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'المرفقات وملفات PDF',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark ? Colors.white : DarbTheme.deepBlue,
              ),
            ),
            const SizedBox(height: 8),
            ...widget.resources.map((r) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    title: Text(r['title_ar'] ?? 'ملف PDF'),
                    trailing: Icon(Icons.open_in_new, color: isDark ? DarbTheme.darkAccent : DarbTheme.primaryBlue),
                    onTap: () async {
                      final url = r['external_url']?.toString() ?? '';
                      if (url.isNotEmpty) {
                        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                )),
          ],
          if (widget.onToggleComplete != null) ...[
            const SizedBox(height: 22),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _completed ? Colors.green : DarbTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: Icon(_completed ? Icons.check_circle : Icons.check_circle_outline),
              label: Text(
                _completed ? 'تمت مذاكرة الدرس ✓' : 'تحديد الدرس كمكتمل',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              onPressed: () async {
                await widget.onToggleComplete!();
                if (mounted) setState(() => _completed = !_completed);
              },
            ),
          ],
        ],
      ),
    );
  }
}


class _SubjectPodcastScreen extends StatefulWidget {
  final String subjectName;
  final List<Map<String, dynamic>> lessons;
  const _SubjectPodcastScreen({required this.subjectName, required this.lessons});

  @override
  State<_SubjectPodcastScreen> createState() => _SubjectPodcastScreenState();
}

class _SubjectPodcastScreenState extends State<_SubjectPodcastScreen> {
  final FlutterTts _tts = FlutterTts();
  int _index = 0;
  bool _playing = false;
  double _rate = 0.46;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('ar-SA');
    _tts.setCompletionHandler(() {
      if (!mounted) return;
      if (_index + 1 < widget.lessons.length) {
        setState(() => _index++);
        _speakCurrent();
      } else {
        setState(() => _playing = false);
      }
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _speakCurrent() async {
    final l = widget.lessons[_index];
    final title = l['title_ar']?.toString() ?? '';
    final summary = (l['summary_md']?.toString() ?? '').trim();
    final content = (l['content_md']?.toString() ?? '').trim();
    final body = (summary.isNotEmpty ? summary : content).replaceAll('**', '').replaceAll('#', '');
    await _tts.setLanguage('ar-SA');
    await _tts.setSpeechRate(_rate);
    setState(() => _playing = true);
    await _tts.speak('$title. $body');
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lessons[_index];
    return Scaffold(
      appBar: AppBar(title: Text('بودكاست — ${widget.subjectName}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  const Icon(Icons.headphones_rounded, color: Colors.white, size: 52),
                  const SizedBox(height: 10),
                  Text('الدرس ${_index + 1} من ${widget.lessons.length}', style: const TextStyle(color: Colors.amberAccent)),
                  const SizedBox(height: 6),
                  Text(l['title_ar']?.toString() ?? '', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 36),
                        onPressed: _index > 0 ? () { _tts.stop(); setState(() => _index--); _speakCurrent(); } : null,
                      ),
                      const SizedBox(width: 12),
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: DarbTheme.deepBlue, size: 34),
                          onPressed: () {
                            if (_playing) {
                              _tts.stop();
                              setState(() => _playing = false);
                            } else {
                              _speakCurrent();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 36),
                        onPressed: _index + 1 < widget.lessons.length ? () { _tts.stop(); setState(() => _index++); _speakCurrent(); } : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: SingleChildScrollView(
                child: FormattedAiView(
                  content: (l['summary_md']?.toString() ?? '').trim().isNotEmpty
                      ? l['summary_md'].toString()
                      : (l['content_md']?.toString() ?? ''),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
