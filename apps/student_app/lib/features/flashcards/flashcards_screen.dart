import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/darb_theme.dart';

class FlashcardsScreen extends StatefulWidget {
  final String? subjectId;
  final String? subjectName;
  const FlashcardsScreen({super.key, this.subjectId, this.subjectName});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  List<Map<String, dynamic>> _cards = [];
  Map<String, String> _statusMap = {}; // id -> 'new' | 'learning' | 'review' | 'mastered'
  bool _loading = true;
  String _selectedUnit = 'الكل';
  String _selectedCat = 'الكل';
  String _selectedStatus = 'الكل';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final savedSrs = prefs.getString('darb_fc_srs_${widget.subjectId ?? "all"}');
    if (savedSrs != null) {
      _statusMap = Map<String, String>.from(jsonDecode(savedSrs) as Map);
    }
    try {
      var q = Supabase.instance.client
          .from('flashcards')
          .select('id, front_text, back_text, unit_title, category')
          .eq('is_public', true);
      if (widget.subjectId != null) {
        q = q.eq('subject_id', widget.subjectId!);
      }
      final data = await q.limit(500);
      _cards = List<Map<String, dynamic>>.from(data);
      await prefs.setString('darb_fc_cache_${widget.subjectId ?? "all"}', jsonEncode(_cards));
    } catch (_) {
      final cached = prefs.getString('darb_fc_cache_${widget.subjectId ?? "all"}');
      if (cached != null) _cards = List<Map<String, dynamic>>.from(jsonDecode(cached) as List);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _setCardStatus(String id, String status) async {
    setState(() => _statusMap[id] = status);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('darb_fc_srs_${widget.subjectId ?? "all"}', jsonEncode(_statusMap));
  }

  String _statusOf(String id) => _statusMap[id] ?? 'new';

  void _startSession(List<Map<String, dynamic>> sessionCards) {
    if (sessionCards.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FlashcardStudySession(
          cards: sessionCards,
          onRate: _setCardStatus,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final units = <String>{'الكل', ..._cards.map((c) => (c['unit_title'] ?? 'عام').toString())}.toList();
    final cats = <String>{'الكل', ..._cards.map((c) => (c['category'] ?? 'المفاهيم الأساسية').toString())}.toList();

    final filtered = _cards.where((c) {
      final id = c['id'].toString();
      final u = (c['unit_title'] ?? 'عام').toString();
      final cat = (c['category'] ?? 'المفاهيم الأساسية').toString();
      final st = _statusOf(id);
      if (_selectedUnit != 'الكل' && u != _selectedUnit) return false;
      if (_selectedCat != 'الكل' && cat != _selectedCat) return false;
      if (_selectedStatus == 'لم تراجع بعد' && st != 'new') return false;
      if (_selectedStatus == 'قيد التعلم' && st != 'learning') return false;
      if (_selectedStatus == 'للمراجعة' && st != 'review') return false;
      if (_selectedStatus == 'متقنة' && st != 'mastered') return false;
      if (_search.trim().isNotEmpty) {
        final s = _search.trim();
        if (!c['front_text'].toString().contains(s) && !c['back_text'].toString().contains(s)) return false;
      }
      return true;
    }).toList();

    final total = _cards.length;
    final masteredCount = _cards.where((c) => _statusOf(c['id'].toString()) == 'mastered').length;
    final reviewCount = _cards.where((c) => _statusOf(c['id'].toString()) == 'review').length;
    final newCount = _cards.where((c) => _statusOf(c['id'].toString()) == 'new').length;
    final masteryPct = total == 0 ? 0 : ((masteredCount / total) * 100).round();

    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName ?? 'البطاقات الذكية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header Stats Card matching 1000183057.jpg
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? DarbTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: isDark ? const Color(0xFF284768) : const Color(0xFFD9E7F4)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: DarbTheme.primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.style_rounded, color: DarbTheme.primaryBlue, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.subjectName ?? 'البطاقات', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                                const Text('مساحة المراجعة الذكية للبطاقات', style: TextStyle(fontSize: 12.5, color: Color(0xFF5F778E))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _statBox('$masteryPct%', 'معدل الحفظ', const Color(0xFF1B8A5A), isDark),
                          const SizedBox(width: 10),
                          _statBox('$newCount', 'جديدة', DarbTheme.primaryBlue, isDark),
                          const SizedBox(width: 10),
                          _statBox('$reviewCount', 'للمراجعة', const Color(0xFFD97706), isDark),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: filtered.isEmpty ? null : () => _startSession(filtered),
                          child: const Text('ابدأ الجلسة الآن'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Unit Selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? DarbTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? const Color(0xFF284768) : const Color(0xFFD9E7F4)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: units.contains(_selectedUnit) ? _selectedUnit : 'الكل',
                      items: units.map((u) => DropdownMenuItem(value: u, child: Text(u == 'الكل' ? 'الوحدة: كل الوحدات' : u))).toList(),
                      onChanged: (v) { if (v != null) setState(() => _selectedUnit = v); },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: cats.map((cat) {
                      final active = _selectedCat == cat;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: active,
                          selectedColor: DarbTheme.primaryBlue,
                          labelStyle: TextStyle(color: active ? Colors.white : null, fontWeight: FontWeight.w700),
                          onSelected: (_) => setState(() => _selectedCat = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                // Status Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['الكل', 'لم تراجع بعد', 'قيد التعلم', 'للمراجعة', 'متقنة'].map((st) {
                      final active = _selectedStatus == st;
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          label: Text(st, style: const TextStyle(fontSize: 12)),
                          selected: active,
                          onSelected: (_) => setState(() => _selectedStatus = st),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'ابحث في البطاقات...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('المكتبة الخاصة بك', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: DarbTheme.lightBlue, borderRadius: BorderRadius.circular(999)),
                      child: Text('${filtered.length} بطاقة', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DarbTheme.primaryBlue)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...filtered.take(60).map((c) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ExpansionTile(
                    title: Text(c['front_text'].toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    subtitle: Text((c['unit_title'] ?? 'عام').toString(), style: const TextStyle(fontSize: 11.5, color: DarbTheme.primaryBlue)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(c['back_text'].toString(), style: const TextStyle(height: 1.6)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              children: [
                                ActionChip(label: const Text('قيد التعلم'), onPressed: () => _setCardStatus(c['id'].toString(), 'learning')),
                                ActionChip(label: const Text('للمراجعة'), onPressed: () => _setCardStatus(c['id'].toString(), 'review')),
                                ActionChip(label: const Text('متقنة ✓'), onPressed: () => _setCardStatus(c['id'].toString(), 'mastered')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
    );
  }

  Widget _statBox(String val, String lbl, Color c, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c)),
            const SizedBox(height: 2),
            Text(lbl, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _FlashcardStudySession extends StatefulWidget {
  final List<Map<String, dynamic>> cards;
  final Future<void> Function(String id, String status) onRate;
  const _FlashcardStudySession({required this.cards, required this.onRate});

  @override
  State<_FlashcardStudySession> createState() => _FlashcardStudySessionState();
}

class _FlashcardStudySessionState extends State<_FlashcardStudySession> {
  int _idx = 0;
  bool _flipped = false;

  Future<void> _rate(String status) async {
    final id = widget.cards[_idx]['id'].toString();
    await widget.onRate(id, status);
    if (!mounted) return;
    if (_idx < widget.cards.length - 1) {
      setState(() { _idx++; _flipped = false; });
    } else {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أحسنت! أنهيت جلسة المراجعة بنجاح.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[_idx];
    return Scaffold(
      appBar: AppBar(title: Text('بطاقة ${_idx + 1} من ${widget.cards.length}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            LinearProgressIndicator(value: (_idx + 1) / widget.cards.length),
            const SizedBox(height: 20),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _flipped = !_flipped),
                child: Card(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _flipped ? 'الإجابة' : (card['unit_title'] ?? 'السؤال').toString(),
                            style: const TextStyle(color: DarbTheme.primaryBlue, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _flipped ? card['back_text'].toString() : card['front_text'].toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.7),
                          ),
                          const SizedBox(height: 22),
                          Text(_flipped ? 'قيّم حفظك بالأسفل' : 'اضغط لعرض الإجابة', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_flipped)
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => _rate('review'), child: const Text('للمراجعة'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(onPressed: () => _rate('learning'), child: const Text('قيد التعلم'))),
                  const SizedBox(width: 8),
                  Expanded(child: ElevatedButton(onPressed: () => _rate('mastered'), child: const Text('متقنة ✓'))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
