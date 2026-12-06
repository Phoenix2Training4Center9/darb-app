import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';
import '../../core/widgets/formatted_ai_view.dart';

class AiTutorScreen extends StatefulWidget {
  final String? subjectName;
  final String? initialPrompt;
  const AiTutorScreen({super.key, this.subjectName, this.initialPrompt});

  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  static const String _endpoint = 'https://darb-app-five.vercel.app/api/ai';
  final _ctrl = TextEditingController();
  final _picker = ImagePicker();
  final List<Map<String, String>> _messages = [
    {
      'sender': 'assistant',
      'text': '## أستاذك الذكي جاهز لمساعدتك\nاكتب أي درس أو نقطة غامضة في المنهج السوداني، أو التقط صورة لمسألة، وسأشرحها لك خطوة بخطوة مع القوانين والأمثلة الامتحانية.',
    }
  ];
  String _mode = 'tutor';
  bool _sending = false;
  int? _remaining;
  String? _pendingImageBase64;
  String? _lastFailedPrompt;

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null && widget.initialPrompt!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(widget.initialPrompt));
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 70, maxWidth: 1200);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _pendingImageBase64 = base64Encode(bytes));
    } catch (_) {}
  }

  Future<void> _send([String? quickPrompt]) async {
    final text = (quickPrompt ?? _ctrl.text).trim();
    final img = _pendingImageBase64;
    if ((text.isEmpty && img == null) || _sending) return;
    if (quickPrompt == null) _ctrl.clear();

    setState(() {
      _lastFailedPrompt = null;
      _messages.add({
        'sender': 'student',
        'text': img != null ? (text.isEmpty ? 'صورة مسألة للحل والشرح' : text) : text,
      });
      _pendingImageBase64 = null;
      _sending = true;
    });

    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) {
        setState(() {
          _messages.add({'sender': 'assistant', 'text': 'يرجى تسجيل الدخول أولاً لاستخدام أستاذك الذكي.'});
          _sending = false;
        });
        return;
      }

      final payload = <String, dynamic>{
        'prompt': text.isEmpty ? 'حلّل هذه الصورة واشرح الحل خطوة بخطوة بالمنهج السوداني' : text,
        'mode': _mode,
        'subject': widget.subjectName ?? '',
      };
      if (img != null) payload['image_base64'] = img;

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode(payload),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        setState(() {
          _messages.add({'sender': 'assistant', 'text': data['reply']?.toString() ?? ''});
          if (data['remaining_today'] is int) _remaining = data['remaining_today'] as int;
        });
      } else {
        _lastFailedPrompt = text;
        if (quickPrompt == null && _ctrl.text.isEmpty) _ctrl.text = text;
        setState(() {
          _messages.add({'sender': 'assistant', 'text': data['error']?.toString() ?? 'تعذر الاتصال بالمساعد.'});
        });
      }
    } catch (_) {
      _lastFailedPrompt = text;
      if (quickPrompt == null && _ctrl.text.isEmpty) _ctrl.text = text;
      setState(() {
        _messages.add({'sender': 'assistant', 'text': 'الشبكة ضعيفة الآن؛ احتفظنا بسؤالك ويمكنك إعادة المحاولة.'});
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openAttachMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: DarbTheme.primaryBlue),
                title: const Text('تصوير مسألة بالكاميرا'),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: DarbTheme.primaryBlue),
                title: const Text('اختيار صورة من الاستوديو'),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
              ),
              ListTile(
                leading: Icon(_mode == 'notebook' ? Icons.school_rounded : Icons.menu_book_rounded, color: DarbTheme.primaryBlue),
                title: Text(_mode == 'notebook' ? 'التبديل لوضع المدرس الذكي' : 'التبديل لوضع دفتر المعرفة'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _mode = _mode == 'notebook' ? 'tutor' : 'notebook');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: widget.subjectName != null ? AppBar(title: Text('أستاذك — ${widget.subjectName}')) : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome_rounded, size: 17, color: DarbTheme.primaryBlue),
                  label: const Text('صوّر مسألة أو ابدأ شرحاً تفاعلياً', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  onPressed: _openAttachMenu,
                ),
                const Spacer(),
                if (_remaining != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: DarbTheme.primaryBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('متبقي: $_remaining', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DarbTheme.primaryBlue)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              itemCount: _messages.length + (_sending ? 1 : 0),
              itemBuilder: (ctx, i) {
                if (i == _messages.length) {
                  return const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 10),
                        Text('جاري إعداد الشرح المفصل...'),
                      ],
                    ),
                  );
                }
                final msg = _messages[i];
                final isUser = msg['sender'] == 'student';
                return Align(
                  alignment: isUser ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
                    decoration: BoxDecoration(
                      color: isUser
                          ? DarbTheme.primaryBlue
                          : (isDark ? DarbTheme.darkCard : Colors.white),
                      borderRadius: BorderRadius.circular(18),
                      border: isUser ? null : Border.all(color: isDark ? const Color(0xFF284768) : const Color(0xFFD9E7F4)),
                    ),
                    child: isUser
                        ? Text(msg['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600))
                        : FormattedAiView(content: msg['text'] ?? ''),
                  ),
                );
              },
            ),
          ),
          if (_lastFailedPrompt != null)
            TextButton.icon(
              onPressed: () => _send(_lastFailedPrompt),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('إعادة إرسال السؤال الأخير'),
            ),
          if (_pendingImageBase64 != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: DarbTheme.lightBlue, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.image_rounded, size: 16, color: DarbTheme.primaryBlue),
                  const SizedBox(width: 6),
                  const Text('صورة جاهزة للإرسال', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DarbTheme.deepBlue)),
                  IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => setState(() => _pendingImageBase64 = null)),
                ],
              ),
            ),
          // Sleek Pill Input Bar matching 1000183053.jpg
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF172B42) : Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: isDark ? const Color(0xFF2B4B6E) : const Color(0xFFD0E1F0)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 3))],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add_rounded, size: 24),
                      color: DarbTheme.primaryBlue,
                      onPressed: _openAttachMenu,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: _mode == 'notebook' ? 'الصق نصاً لتلخيصه في دفتر المعرفة...' : 'كيف يمكنني مساعدتك الآن؟',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: DarbTheme.primaryBlue,
                      child: IconButton(
                        icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                        onPressed: _sending ? null : () => _send(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
