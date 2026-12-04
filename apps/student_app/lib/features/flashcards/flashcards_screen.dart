import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  List<Map<String, dynamic>> _cards = [];
  int _index = 0;
  bool _showBack = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    setState(() => _loading = true);
    try {
      final data = await Supabase.instance.client
          .from('flashcards')
          .select('id, front_text, back_text, interval_days, ease_factor, owner_id')
          .order('next_review_at', ascending: true);
      if (mounted) {
        setState(() {
          _cards = List<Map<String, dynamic>>.from(data);
          _index = 0;
          _showBack = false;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rateCard(int days) async {
    if (_cards.isEmpty) return;
    final card = _cards[_index];
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final nextDate = DateTime.now().add(Duration(days: days)).toIso8601String();
    if (card['owner_id'] == userId) {
      try {
        await Supabase.instance.client.from('flashcards').update({
          'interval_days': days,
          'next_review_at': nextDate,
        }).eq('id', card['id']);
      } catch (_) {}
    }
    setState(() {
      _showBack = false;
      if (_index + 1 < _cards.length) {
        _index++;
      } else {
        _index = 0;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أحسنت! أتممت مراجعة جميع البطاقات المتاحة.')),
        );
      }
    });
  }

  Future<void> _showAddDialog() async {
    final frontCtrl = TextEditingController();
    final backCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة بطاقة مراجعة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: frontCtrl, decoration: const InputDecoration(labelText: 'السؤال / المصطلح')),
            const SizedBox(height: 10),
            TextField(controller: backCtrl, decoration: const InputDecoration(labelText: 'الإجابة / التعريف'), maxLines: 2),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
            onPressed: () async {
              if (frontCtrl.text.trim().isEmpty || backCtrl.text.trim().isEmpty) return;
              final uid = Supabase.instance.client.auth.currentUser?.id;
              if (uid == null) return;
              await Supabase.instance.client.from('flashcards').insert({
                'owner_id': uid,
                'front_text': frontCtrl.text.trim(),
                'back_text': backCtrl.text.trim(),
                'is_public': false,
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _loadCards();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: DarbTheme.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('بطاقة جديدة'),
      ),
      body: _cards.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لا توجد بطاقات مراجعة بعد. أضف أول بطاقة من الزر بالأسفل أو من لوحة الإدارة.', textAlign: TextAlign.center),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'البطاقة ${_index + 1} من ${_cards.length}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: DarbTheme.primaryBlue, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => setState(() => _showBack = !_showBack),
                    child: Card(
                      color: _showBack ? DarbTheme.lightBlue : Colors.white,
                      child: Container(
                        height: 220,
                        padding: const EdgeInsets.all(24),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _showBack ? 'الإجابة' : 'السؤال (اضغط لقلب البطاقة)',
                              style: const TextStyle(fontSize: 12, color: DarbTheme.primaryBlue, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _showBack ? (_cards[_index]['back_text'] ?? '') : (_cards[_index]['front_text'] ?? ''),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: DarbTheme.deepBlue),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_showBack)
                    Row(
                      children: [
                        Expanded(child: OutlinedButton(onPressed: () => _rateCard(1), child: const Text('صعب (غداً)'))),
                        const SizedBox(width: 8),
                        Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue), onPressed: () => _rateCard(3), child: const Text('جيد (3 أيام)'))),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(onPressed: () => _rateCard(7), child: const Text('سهل (أسبوع)'))),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
