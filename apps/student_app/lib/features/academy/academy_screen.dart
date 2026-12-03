import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';

class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key});

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  List<dynamic> _subjects = [];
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
          .select('id, name_ar, name_en, sort_order')
          .eq('is_published', true)
          .order('sort_order');
      setState(() => _subjects = data);
    } catch (_) {
      setState(() => _error = 'تعذر جلب المواد من الخادم. يمكنك مراجعة الدروس المحفوظة في تبويب المحفوظات.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSampleLessonOffline(Map<String, dynamic> sub) async {
    await LocalDb.saveLessonOffline(
      id: sub['id'].toString(),
      subjectName: sub['name_ar'] ?? 'مادة',
      titleAr: 'ملخص تمهيدي: ${sub['name_ar']}',
      contentMd: 'تم حفظ هذه المادة للعمل دون إنترنت.',
      summaryMd: 'نسخة محلية محفوظة في SQLite.',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ المادة للعمل دون إنترنت')),
      );
    }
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
    if (_subjects.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('لا توجد مواد منشورة بعد. يمكن إضافتها من لوحة الإدارة.', textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _subjects.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final sub = _subjects[i] as Map<String, dynamic>;
        return Card(
          child: ListTile(
            title: Text(sub['name_ar'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.deepBlue)),
            subtitle: Text(sub['name_en'] ?? ''),
            trailing: IconButton(
              icon: const Icon(Icons.download_for_offline_outlined, color: DarbTheme.primaryBlue),
              onPressed: () => _saveSampleLessonOffline(sub),
            ),
          ),
        );
      },
    );
  }
}
