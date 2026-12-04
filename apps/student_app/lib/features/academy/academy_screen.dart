import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';

class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key});

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  List<Map<String, dynamic>> _subjects = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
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
          .order('sort_order');
      setState(() => _subjects = List<Map<String, dynamic>>.from(data));
    } catch (_) {
      setState(() => _error = 'تعذر جلب المواد من الخادم. يمكنك مراجعة الدروس المحفوظة في تبويب المحفوظات.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _bySlug(String slug) {
    return _subjects.where((s) {
      final tr = s['academic_tracks'] as Map<String, dynamic>?;
      return tr?['slug'] == slug;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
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

    final sections = [
      {'slug': 'grade-12-core', 'title': 'المواد الأساسية', 'icon': Icons.star_outline},
      {'slug': 'grade-12-scientific', 'title': 'المساق العلمي', 'icon': Icons.science_outlined},
      {'slug': 'grade-12-literary', 'title': 'المساق الأدبي', 'icon': Icons.history_edu_outlined},
    ];

    return RefreshIndicator(
      onRefresh: _loadSubjects,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: sections.map((sec) {
          final items = _bySlug(sec['slug'] as String);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              initiallyExpanded: sec['slug'] == 'grade-12-core',
              leading: CircleAvatar(
                backgroundColor: DarbTheme.lightBlue,
                child: Icon(sec['icon'] as IconData, color: DarbTheme.primaryBlue),
              ),
              title: Text(
                sec['title'] as String,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: DarbTheme.deepBlue),
              ),
              subtitle: Text('${items.length} مواد'),
              children: items.isEmpty
                  ? [const ListTile(title: Text('لا توجد مواد في هذا القسم بعد.'))]
                  : items.map((sub) {
                      return ListTile(
                        leading: const Icon(Icons.menu_book_outlined, color: DarbTheme.primaryBlue),
                        title: Text(sub['name_ar'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 15, color: DarbTheme.primaryBlue),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SubjectUnitsScreen(
                              subjectId: sub['id'].toString(),
                              subjectName: sub['name_ar'] ?? '',
                            ),
                          ),
                        ),
                      );
                    }).toList(),
            ),
          );
        }).toList(),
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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    try {
      final data = await Supabase.instance.client
          .from('units')
          .select('id, title_ar, lessons(id, title_ar, content_md, summary_md, is_published, lesson_resources(id, title_ar, resource_type, external_url))')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('sort_order');
      if (mounted) {
        setState(() {
          _units = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _units.isEmpty
              ? const Center(child: Text('لا توجد وحدات أو دروس منشورة في هذه المادة بعد.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _units.length,
                  itemBuilder: (context, i) {
                    final u = _units[i];
                    final lessons = List<Map<String, dynamic>>.from(u['lessons'] ?? [])
                        .where((l) => l['is_published'] == true)
                        .toList();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ExpansionTile(
                        initiallyExpanded: i == 0,
                        title: Text(u['title_ar'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.deepBlue)),
                        children: lessons.isEmpty
                            ? [const ListTile(title: Text('لا توجد دروس منشورة في هذه الوحدة بعد.'))]
                            : lessons.map((l) {
                                final resources = List<Map<String, dynamic>>.from(l['lesson_resources'] ?? []);
                                return ListTile(
                                  leading: const Icon(Icons.article_outlined, color: DarbTheme.primaryBlue),
                                  title: Text(l['title_ar'] ?? ''),
                                  subtitle: resources.isNotEmpty ? Text('${resources.length} مرفق PDF') : null,
                                  trailing: IconButton(
                                    icon: const Icon(Icons.download_for_offline_outlined, color: DarbTheme.primaryBlue),
                                    onPressed: () async {
                                      await LocalDb.saveLessonOffline(
                                        id: l['id'].toString(),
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
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => LessonReaderScreen(
                                        lessonId: l['id'].toString(),
                                        subjectName: widget.subjectName,
                                        title: l['title_ar'] ?? '',
                                        content: l['content_md'] ?? '',
                                        summary: l['summary_md'] ?? '',
                                        resources: resources,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                      ),
                    );
                  },
                ),
    );
  }
}

class LessonReaderScreen extends StatelessWidget {
  final String lessonId;
  final String subjectName;
  final String title;
  final String content;
  final String summary;
  final List<Map<String, dynamic>> resources;

  const LessonReaderScreen({
    super.key,
    required this.lessonId,
    required this.subjectName,
    required this.title,
    required this.content,
    required this.summary,
    this.resources = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_for_offline_outlined),
            onPressed: () async {
              await LocalDb.saveLessonOffline(
                id: lessonId,
                subjectName: subjectName,
                titleAr: title,
                contentMd: content,
                summaryMd: summary,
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
        padding: const EdgeInsets.all(18),
        children: [
          Text(subjectName, style: const TextStyle(color: DarbTheme.primaryBlue, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: DarbTheme.deepBlue)),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                content.isEmpty ? 'لم يُضف نص الشرح بعد.' : content,
                style: const TextStyle(fontSize: 15, height: 1.7),
              ),
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: DarbTheme.lightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ملخص الدرس', style: TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.deepBlue)),
                  const SizedBox(height: 6),
                  Text(summary, style: const TextStyle(fontSize: 14, height: 1.6)),
                ],
              ),
            ),
          ],
          if (resources.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('المرفقات وملفات PDF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: DarbTheme.deepBlue)),
            const SizedBox(height: 8),
            ...resources.map((r) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    title: Text(r['title_ar'] ?? 'ملف PDF'),
                    trailing: const Icon(Icons.open_in_new, color: DarbTheme.primaryBlue),
                    onTap: () async {
                      final url = r['external_url']?.toString() ?? '';
                      if (url.isNotEmpty) {
                        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
