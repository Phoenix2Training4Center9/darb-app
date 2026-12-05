import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

class AiTutorScreen extends StatefulWidget {
  final String? subjectName;
  const AiTutorScreen({super.key, this.subjectName});

  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  static const String _endpoint = 'https://darb-app-five.vercel.app/api/ai';
  final _ctrl = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'sender': 'assistant',
      'text': 'أهلاً بك! أنا معلم دَرْب الذكي. اسألني في أي مادة أو الصق ملخصاً في وضع "دفتر المعرفة" لألخصه وأصنع لك أسئلة تدريبية.',
    }
  ];
  String _mode = 'tutor';
  bool _sending = false;
  int? _remaining;

  Future<void> _send([String? quickPrompt]) async {
    final text = (quickPrompt ?? _ctrl.text).trim();
    if (text.isEmpty || _sending) return;
    if (quickPrompt == null) _ctrl.clear();

    setState(() {
      _messages.add({'sender': 'student', 'text': text});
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

      final res = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'prompt': text, 'mode': _mode, 'subject': widget.subjectName ?? ''}),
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
              ActionChip(label: const Text('اشرح لي خطوة بخطوة'), onPressed: () => _send('اشرح لي قانون أوم خطوة بخطوة مع مثال بسيط')),
              const SizedBox(width: 6),
              ActionChip(label: const Text('اختبرني بسؤال'), onPressed: () => _send('اطرح علي سؤالاً تدريبياً في الفيزياء ثم صحح إجابتي')),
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
                alignment: isMe ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(maxWidth: 320),
                  decoration: BoxDecoration(
                    color: isMe ? DarbTheme.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: isMe ? null : Border.all(color: const Color(0xFFDCEAF7)),
                  ),
                  child: Text(
                    m['text'] ?? '',
                    style: TextStyle(color: isMe ? Colors.white : DarbTheme.textDark, height: 1.5),
                  ),
                ),
              );
            },
          ),
        ),
        if (_sending) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: _mode == 'notebook' ? 'الصق نص الدرس أو ملاحظاتك...' : 'اكتب سؤالك للمدرس الذكي...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                onPressed: _sending ? null : () => _send(),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
