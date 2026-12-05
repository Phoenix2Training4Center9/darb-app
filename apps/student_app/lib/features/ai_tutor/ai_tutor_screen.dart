import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';
import '../../core/widgets/formatted_ai_view.dart';

class AiTutorScreen extends StatefulWidget {
  final String? subjectName;
  const AiTutorScreen({super.key, this.subjectName});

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
      'text': '## أهلاً بك في المدرس الذكي\nاسألني في أي مادة من المنهج السوداني، أو صوّر مسألة بالكاميرا، أو الصق ملخصاً في وضع **دفتر المعرفة** لألخصه وأصنع لك أسئلة تدريبية.',
    }
  ];
  String _mode = 'tutor';
  bool _sending = false;
  int? _remaining;
  String? _pendingImageBase64;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 70, maxWidth: 1200);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() => _pendingImageBase64 = base64Encode(bytes));
      }
    } catch (_) {}
  }

  Future<void> _send([String? quickPrompt]) async {
    final text = (quickPrompt ?? _ctrl.text).trim();
    final img = _pendingImageBase64;
    if ((text.isEmpty && img == null) || _sending) return;
    if (quickPrompt == null) _ctrl.clear();

    setState(() {
      _messages.add({
        'sender': 'student',
        'text': img != null ? (text.isEmpty ? '📷 [صورة مسألة للتحليل والحل]' : '📷 $text') : text,
      });
      _pendingImageBase64 = null;
      _sending = true;
    });

    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) {
        setState(() {
          _messages.add({'sender': 'assistant', 'text': 'يرجى تسجيل الدخول أولاً.'});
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
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        setState(() {
          _messages.add({'sender': 'assistant', 'text': data['reply']?.toString() ?? ''});
          if (data['remaining_today'] is int) _remaining = data['remaining_today'] as int;
        });
      } else {
        setState(() {
          _messages.add({'sender': 'assistant', 'text': data['error']?.toString() ?? 'تعذر الاتصال بالمساعد.'});
        });
      }
    } catch (_) {
      setState(() {
        _messages.add({'sender': 'assistant', 'text': 'تعذر الاتصال بالخادم، تأكد من الإنترنت.'});
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'tutor', label: Text('المدرس الذكي')),
                    ButtonSegment(value: 'notebook', label: Text('دفتر المعرفة')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (v) => setState(() => _mode = v.first),
                ),
              ),
              if (_remaining != null) ...[
                const SizedBox(width: 8),
                Chip(label: Text('متبقي: $_remaining')),
              ],
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.camera_alt_rounded, size: 16),
                label: const Text('صوّر مسألة للحل'),
                onPressed: () => _pickImage(ImageSource.camera),
              ),
              const SizedBox(width: 6),
              ActionChip(label: const Text('اشرح لي خطوة بخطوة'), onPressed: () => _send('اشرح لي هذا القانون وفق المنهج السوداني بالعربية مع مثال بسيط')),
              const SizedBox(width: 6),
              ActionChip(label: const Text('اختبرني بسؤال'), onPressed: () => _send('اطرح علي سؤالاً تدريبياً في الشهادة السودانية ثم صحح إجابتي')),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _messages.length,
            itemBuilder: (context, i) {
              final m = _messages[i];
              final isMe = m['sender'] == 'student';
              return Align(
                alignment: isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.90),
                  decoration: BoxDecoration(
                    color: isMe
                        ? DarbTheme.primaryBlue
                        : (isDark ? const Color(0xFF132940) : Colors.white),
                    borderRadius: BorderRadius.circular(16),
                    border: isMe ? null : Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.2)),
                  ),
                  child: isMe
                      ? Text(m['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5))
                      : FormattedAiView(content: m['text'] ?? '', showCopyButton: i > 0),
                ),
              );
            },
          ),
        ),
        if (_pendingImageBase64 != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: DarbTheme.primaryBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.image_rounded, color: DarbTheme.primaryBlue, size: 20),
                const SizedBox(width: 8),
                const Expanded(child: Text('تم إرفاق صورة المسألة — أضف سؤالك أو اضغط إرسال', style: TextStyle(fontSize: 12))),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(() => _pendingImageBase64 = null),
                ),
              ],
            ),
          ),
        if (_sending) const LinearProgressIndicator(minHeight: 2),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'الكاميرا',
                  icon: const Icon(Icons.camera_alt_rounded, color: DarbTheme.primaryBlue),
                  onPressed: _sending ? null : () => _pickImage(ImageSource.camera),
                ),
                IconButton(
                  tooltip: 'المعرض',
                  icon: const Icon(Icons.photo_library_rounded, color: DarbTheme.primaryBlue),
                  onPressed: _sending ? null : () => _pickImage(ImageSource.gallery),
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'اكتب سؤالك هنا...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                  onPressed: _sending ? null : () => _send(),
                  child: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
