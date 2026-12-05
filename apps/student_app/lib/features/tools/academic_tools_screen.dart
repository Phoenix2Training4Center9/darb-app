import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:math_expressions/math_expressions.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

const String _aiEndpoint = 'https://darb-app-five.vercel.app/api/ai';

Future<String> _callAiMode(String mode, String prompt) async {
  final token = Supabase.instance.client.auth.currentSession?.accessToken;
  if (token == null) return 'يرجى تسجيل الدخول أولاً.';
  try {
    final res = await http.post(
      Uri.parse(_aiEndpoint),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({'prompt': prompt, 'mode': mode}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200) return data['reply']?.toString() ?? '';
    return data['error']?.toString() ?? 'تعذر الاتصال بالخادم.';
  } catch (_) {
    return 'تعذر الاتصال بالخادم، تأكد من الإنترنت.';
  }
}

// 1. AI Translation Screen
class AiTranslateScreen extends StatefulWidget {
  const AiTranslateScreen({super.key});

  @override
  State<AiTranslateScreen> createState() => _AiTranslateScreenState();
}

class _AiTranslateScreenState extends State<AiTranslateScreen> {
  final _ctrl = TextEditingController();
  String _result = '';
  bool _loading = false;

  Future<void> _translate() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _loading = true);
    final reply = await _callAiMode('translate', text);
    if (mounted) setState(() { _result = reply; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الترجمة بالذكاء الاصطناعي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _ctrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'أدخل النص أو الجملة (عربي أو إنجليزي)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _loading ? null : _translate,
            icon: const Icon(Icons.translate),
            label: Text(_loading ? 'جاري الترجمة...' : 'ترجم الآن مع شرح الزمن والمفردات'),
          ),
          if (_result.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(_result, style: const TextStyle(fontSize: 15, height: 1.6)))),
          ],
        ],
      ),
    );
  }
}

// 2. Irab (Arabic Grammar Parser) Screen
class IrabScreen extends StatefulWidget {
  const IrabScreen({super.key});

  @override
  State<IrabScreen> createState() => _IrabScreenState();
}

class _IrabScreenState extends State<IrabScreen> {
  final _ctrl = TextEditingController();
  String _result = '';
  bool _loading = false;

  Future<void> _parse() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _loading = true);
    final reply = await _callAiMode('irab', 'أعرب الجملة التالية إعراباً تفصيلياً دقيقاً: $text');
    if (mounted) setState(() { _result = reply; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعراب التفصيلي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'أدخل الجملة أو البيت الشعري أو الآية',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _loading ? null : _parse,
            icon: const Icon(Icons.spellcheck),
            label: Text(_loading ? 'جاري الإعراب...' : 'أعرب الجملة بالتفصيل'),
          ),
          if (_result.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(_result, style: const TextStyle(fontSize: 15, height: 1.7)))),
          ],
        ],
      ),
    );
  }
}

// 3. Dictionary Screen (Islamic, Arabic, English)
class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  String _subject = 'islamic';
  String _subTab = 'sub1';
  String _query = '';

  static const _islamicTerms = [
    {'w': 'فرضناها', 'm': 'أوجبنا ما فيها من الأحكام على سبيل القطع والإلزام (سورة النور).'},
    {'w': 'تذكرون', 'm': 'تتقون المحارم وتتعظون (سورة النور).'},
    {'w': 'المحصنات', 'm': 'العفيفات الحرائر البالغات العاقلات المسلمات.'},
    {'w': 'يدرأ', 'm': 'يدفع (يدرأ عنها العذاب).'},
    {'w': 'الإفك', 'm': 'أقبح الكذب وأفحشه (حادثة الإفك).'},
    {'w': 'عصبة', 'm': 'جماعة من الأربعة فصاعداً.'},
    {'w': 'تولى كبره', 'm': 'تولى معظمه (عبد الله بن أبي بن سلول).'},
    {'w': 'أفضتم فيه', 'm': 'خضتم واندفعتم فيه.'},
    {'w': 'تلقونه', 'm': 'تتلقونه ويأخذه بعضكم عن بعض.'},
    {'w': 'لا يأتل', 'm': 'لا يحلف (في قصة أبي بكر ومسطح).'},
    {'w': 'تستأنسوا', 'm': 'تستأذنوا، وهو ضد الاستيحاش.'},
    {'w': 'الخُمُر', 'm': 'مفردها خمار، وهو ما تغطي به المرأة رأسها.'},
    {'w': 'الجيوب', 'm': 'مفردها جيب، وهو فتحة أعلى القميص عند الصدر.'},
    {'w': 'الأيامى', 'm': 'جمع أيم، وهو من لا زوج له من الرجال والنساء.'},
    {'w': 'يبتغون الكتاب', 'm': 'يطلبون المكاتبة ليصبحوا أحراراً.'},
    {'w': 'المشكاة', 'm': 'الكوّة غير النافذة في الحائط.'},
    {'w': 'دُريّ', 'm': 'مضيء متلألئ نسبة إلى الدر في صفائه.'},
    {'w': 'السراب', 'm': 'الشعاع المنعكس وسط النهار يحسبه الرائي ماءً.'},
    {'w': 'بحر لُجّي', 'm': 'بحر عميق كثير الماء.'},
    {'w': 'الودق', 'm': 'المطر.'},
    {'w': 'السنا', 'm': 'ضوء البرق.'},
    {'w': 'يتسللون لواذاً', 'm': 'يخرجون خفية مستتراً بعضهم ببعض.'},
    {'w': 'يوصيكم', 'm': 'يأمركم ويفرض عليكم (آيات المواريث).'},
    {'w': 'الكلالة', 'm': 'الميت الذي ليس له والد ولا ولد.'},
    {'w': 'أربى', 'm': 'أزيد عدداً أو عدة (سورة النحل).'},
    {'w': 'دخلاً', 'm': 'غشاً وخيانة.'},
    {'w': 'هوناً', 'm': 'الرفق والسكينة والوقار (عباد الرحمن).'},
    {'w': 'قواماً', 'm': 'العدل والتوسط بين الإسراف والتقتير.'},
    {'w': 'غراماً', 'm': 'هلاكاً وخسراناً ملازماً.'},
    {'w': 'الغُرّة', 'm': 'نصف عشر الدية (تعادل خمساً من الإبل) في الإجهاض.'},
    {'w': 'بضع', 'm': 'العدد من 3 إلى 9 (بضع وستون شعبة).'},
    {'w': 'فسددوا وقاربوا', 'm': 'الزموا السداد والتوسط وإن عجزتم فاقتربوا من الأكمل.'},
    {'w': 'الغدوة والروحة والدلجة', 'm': 'أول النهار، بعد الزوال، وآخر الليل.'},
    {'w': 'الأُترُجّة', 'm': 'فاكهة طيبة الطعم والريح (مثل المؤمن القارئ).'},
  ];

  static const _arabicLitTerms = [
    {'w': 'الأدب والمطالعة', 'm': 'سيُملأ بالكامل تلقائياً بمجرد رفع كتاب الأدب والمطالعة.'},
  ];

  static const _arabicBalaghaTerms = [
    {'w': 'البلاغة', 'm': 'مطابقة الكلام لمقتضى الحال مع فصاحته. (سيُملأ بكل مفردات وأبيات البلاغة عند رفع الكتاب).'},
  ];

  static const _englishVocab = [
    {'w': 'Curriculum (n.)', 'm': 'المنهج الدراسي — يُستخدم في وصف المواد المقررة (Present/Past).'},
  ];

  static const _englishLit = [
    {'w': 'Treasure Island / Literature', 'm': 'التواريخ والأحداث والشخصيات ستُضاف كاملة عند رفع كتاب الأدب الإنجليزي.'},
  ];

  List<Map<String, String>> _currentList() {
    List<Map<String, String>> base;
    if (_subject == 'islamic') {
      base = _islamicTerms;
    } else if (_subject == 'arabic') {
      base = _subTab == 'sub1' ? _arabicLitTerms : _arabicBalaghaTerms;
    } else {
      base = _subTab == 'sub1' ? _englishVocab : _englishLit;
    }
    if (_query.isEmpty) return base;
    return base.where((e) => e['w']!.contains(_query) || e['m']!.contains(_query)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _currentList();
    return Scaffold(
      appBar: AppBar(title: const Text('قاموس الكلمات والمصطلحات')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'islamic', label: Text('الإسلامية')),
                ButtonSegment(value: 'arabic', label: Text('العربية')),
                ButtonSegment(value: 'english', label: Text('الإنجليزية')),
              ],
              selected: {_subject},
              onSelectionChanged: (s) => setState(() { _subject = s.first; _subTab = 'sub1'; }),
            ),
          ),
          if (_subject == 'arabic')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'sub1', label: Text('الأدب والمطالعة')),
                  ButtonSegment(value: 'sub2', label: Text('البلاغة')),
                ],
                selected: {_subTab},
                onSelectionChanged: (s) => setState(() => _subTab = s.first),
              ),
            ),
          if (_subject == 'english')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'sub1', label: Text('الكتاب المدرسي')),
                  ButtonSegment(value: 'sub2', label: Text('الأدب (التواريخ والشخصيات)')),
                ],
                selected: {_subTab},
                onSelectionChanged: (s) => setState(() => _subTab = s.first),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث عن كلمة أو معنى...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: list.length,
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  title: Text(list[i]['w']!, style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                  subtitle: Text(list[i]['m']!),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 4. Scientific Calculator Screen
class ScientificCalculatorScreen extends StatefulWidget {
  const ScientificCalculatorScreen({super.key});

  @override
  State<ScientificCalculatorScreen> createState() => _ScientificCalculatorScreenState();
}

class _ScientificCalculatorScreenState extends State<ScientificCalculatorScreen> {
  String _expr = '';
  String _ans = '0';
  bool _deg = true;

  void _append(String s) => setState(() => _expr += s);

  void _clear() => setState(() { _expr = ''; _ans = '0'; });

  void _backspace() {
    if (_expr.isNotEmpty) setState(() => _expr = _expr.substring(0, _expr.length - 1));
  }

  void _eval() {
    if (_expr.isEmpty) return;
    try {
      String parsed = _expr
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('π', '${math.pi}')
          .replaceAll('e', '${math.e}')
          .replaceAll('Ans', _ans)
          .replaceAll('√(', 'sqrt(');
      if (_deg) {
        parsed = parsed.replaceAllMapped(RegExp(r'(sin|cos|tan)\(([^)]+)\)'), (m) {
          return '${m[1]}((${m[2]})*${math.pi}/180)';
        });
      }
      final p = Parser();
      final exp = p.parse(parsed);
      final cm = ContextModel();
      final val = exp.evaluate(EvaluationType.REAL, cm);
      setState(() {
        _ans = val.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
      });
    } catch (_) {
      setState(() => _ans = 'خطأ');
    }
  }

  Widget _btn(String label, {VoidCallback? onTap, Color? bg, Color? fg}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: bg ?? (isDark ? DarbTheme.darkCard : Colors.white),
            foregroundColor: fg ?? (isDark ? Colors.white : DarbTheme.deepBlue),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onTap ?? () => _append(label),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الآلة الحاسبة العلمية'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _deg = !_deg),
            child: Text(_deg ? 'DEG' : 'RAD', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A2B24) : const Color(0xFFE7F2EA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_expr.isEmpty ? '0' : _expr, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 8),
                  Text(_ans, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                ],
              ),
            ),
            const Spacer(),
            Row(children: [_btn('sin(', onTap: () => _append('sin(')), _btn('cos(', onTap: () => _append('cos(')), _btn('tan(', onTap: () => _append('tan(')), _btn('ln(', onTap: () => _append('ln('))]),
            Row(children: [_btn('√(', onTap: () => _append('√(')), _btn('^2', onTap: () => _append('^2')), _btn('^', onTap: () => _append('^')), _btn('π'), _btn('e')]),
            Row(children: [_btn('('), _btn(')'), _btn('Ans'), _btn('⌫', onTap: _backspace, bg: Colors.orange.withOpacity(0.2)), _btn('AC', onTap: _clear, bg: Colors.red.withOpacity(0.2), fg: Colors.red)]),
            Row(children: [_btn('7'), _btn('8'), _btn('9'), _btn('÷')]),
            Row(children: [_btn('4'), _btn('5'), _btn('6'), _btn('×')]),
            Row(children: [_btn('1'), _btn('2'), _btn('3'), _btn('-')]),
            Row(children: [_btn('0'), _btn('.'), _btn('=', onTap: _eval, bg: DarbTheme.primaryBlue, fg: Colors.white), _btn('+')]),
          ],
        ),
      ),
    );
  }
}

// 5. PDF Tools & Paper Scanner Screen
class PdfAndScannerScreen extends StatefulWidget {
  final bool startInScanner;
  const PdfAndScannerScreen({super.key, this.startInScanner = false});

  @override
  State<PdfAndScannerScreen> createState() => _PdfAndScannerScreenState();
}

class _PdfAndScannerScreenState extends State<PdfAndScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final _watermarkCtrl = TextEditingController();
  bool _busy = false;
  bool _enhanceScan = true;

  Future<void> _imagesToPdf({required bool fromCamera}) async {
    setState(() => _busy = true);
    try {
      List<XFile> picked = [];
      if (fromCamera) {
        final one = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
        if (one != null) picked.add(one);
      } else {
        picked = await _picker.pickMultiImage(imageQuality: 85);
      }
      if (picked.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final doc = pw.Document();
      final wm = _watermarkCtrl.text.trim();

      for (final file in picked) {
        Uint8List bytes = await file.readAsBytes();
        if (_enhanceScan) {
          final decoded = img.decodeImage(bytes);
          if (decoded != null) {
            final gray = img.grayscale(decoded);
            final contrasted = img.adjustColor(gray, contrast: 1.45, brightness: 1.05);
            bytes = Uint8List.fromList(img.encodeJpg(contrasted, quality: 85));
          }
        }
        final pwImg = pw.MemoryImage(bytes);
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (ctx) => pw.Stack(
              children: [
                pw.Center(child: pw.Image(pwImg, fit: pw.BoxFit.contain)),
                if (wm.isNotEmpty)
                  pw.Positioned(
                    bottom: 14,
                    right: 18,
                    child: pw.Text(wm, style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
                  ),
              ],
            ),
          ),
        );
      }

      final pdfBytes = await doc.save();
      await Printing.sharePdf(bytes: pdfBytes, filename: 'darb_scan_${DateTime.now().millisecondsSinceEpoch}.pdf');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إنشاء الملف: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.startInScanner ? 'سكنر الورق والسبورة PDF' : 'أدوات الـ PDF والصور')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('سكنر ذاكر وأدوات الملفات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                  const SizedBox(height: 6),
                  const Text('صوّر السبورة أو المذكرات وحوّلها إلى PDF واضح ونظيف مع إمكانية إضافة علامة مائية باسمك.'),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('توضيح الورقة والسبورة (سكنر ذكي)'),
                    subtitle: const Text('تحسين التباين وتنظيف الخلفية الباهتة'),
                    value: _enhanceScan,
                    onChanged: (v) => setState(() => _enhanceScan = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _watermarkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'علامة مائية اختيارية (اكتب اسمك)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: DarbTheme.lightBlue, child: Icon(Icons.camera_alt, color: DarbTheme.primaryBlue)),
              title: const Text('تصوير الورق أو السبورة ← PDF', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('التقط صورة بالكاميرا وحوّلها فوراً'),
              trailing: _busy ? const CircularProgressIndicator() : const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _busy ? null : () => _imagesToPdf(fromCamera: true),
            ),
          ),
          Card(
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: DarbTheme.lightBlue, child: Icon(Icons.photo_library, color: DarbTheme.primaryBlue)),
              title: const Text('دمج عدة صور من المعرض ← PDF واحد', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('اختر صفحات المذكرة واجمعها بالترتيب'),
              trailing: _busy ? const CircularProgressIndicator() : const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _busy ? null : () => _imagesToPdf(fromCamera: false),
            ),
          ),
        ],
      ),
    );
  }
}
