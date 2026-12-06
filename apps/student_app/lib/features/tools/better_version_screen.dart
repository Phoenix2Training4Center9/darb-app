import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/darb_theme.dart';
import 'study_tools_screen.dart';

class BetterVersionScreen extends StatefulWidget {
  const BetterVersionScreen({super.key});

  @override
  State<BetterVersionScreen> createState() => _BetterVersionScreenState();
}

class _BetterVersionScreenState extends State<BetterVersionScreen> {
  int _gardenDays = 0;

  @override
  void initState() {
    super.initState();
    _loadGarden();
  }

  Future<void> _loadGarden() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _gardenDays = p.getInt('garden_trees_count') ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نسخة أفضل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GardenChallengeScreen()))
                .then((_) => _loadGarden()),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: DarbTheme.primaryBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: DarbTheme.primaryBlue.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('تحدي حديقتي — 31 يوماً', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                      Chip(label: Text('$_gardenDays من 31')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('تحدي اليوم بانتظارك — اضغط لفتح شبكة الأيام وتنمية حديقتك', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(31, (i) {
                      final done = i < _gardenDays;
                      return Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: done ? Colors.green.withValues(alpha: 0.22) : Colors.grey.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: done ? Colors.green : Colors.transparent),
                        ),
                        child: Icon(done ? Icons.eco_rounded : Icons.circle_outlined, size: 14, color: done ? Colors.green : Colors.grey),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('مساحتك الخاصة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              _spaceCard(context, 'حاسب نفسك', Icons.fact_check_rounded, Colors.teal, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _SelfAccountabilityScreen()));
              }),
              const SizedBox(width: 8),
              _spaceCard(context, 'مصروفي', Icons.account_balance_wallet_rounded, Colors.amber.shade700, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ExpenseTrackerScreen()));
              }),
              const SizedBox(width: 8),
              _spaceCard(context, 'فضفضة', Icons.favorite_rounded, Colors.pink, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _PrivateJournalScreen()));
              }),
            ],
          ),
          const SizedBox(height: 20),
          const Text('القرب من الله', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _spiritualTile(context, 'الورد القرآني (المصحف الشريف)', 'تصفّح سور المصحف الشريف كاملة مباشرة', Icons.menu_book_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _MushafScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'آية وأثر + تلاوة النور ومحمد', 'استمع لسورتي النور ومحمد كاملتين بصوت 6 قراء', Icons.headphones_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _AyahAndSurahAudioScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'المتشابهات', 'الآيات المتشابهة في القرآن الكريم والفروق بينها', Icons.compare_arrows_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _MutashabihatScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'أذكار المسلم', 'أذكار الصباح والمساء كاملة بعدّاد تفاعلي', Icons.wb_sunny_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _AdhkarScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'المسبحة', 'أذكار متعددة مع عدّاد 33 / 100 / مفتوح', Icons.grain_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _TasbihScreen()));
                }),
                const Divider(height: 1),
                _spiritualTile(context, 'ما يلزمك قبل المذاكرة', 'الأدعية والأذكار المأثورة وآداب التحصيل والحفظ', Icons.auto_stories_rounded, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _BeforeStudyDuasScreen()));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _spaceCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _spiritualTile(BuildContext context, String title, String subtitle, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: DarbTheme.primaryBlue.withValues(alpha: 0.12),
        child: Icon(icon, color: DarbTheme.primaryBlue),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _MushafScreen extends StatefulWidget {
  const _MushafScreen();

  @override
  State<_MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<_MushafScreen> {
  static const _featuredSurahs = [
    {'num': 1, 'name': 'سورة الفاتحة'},
    {'num': 24, 'name': 'سورة النور (مقرر الشهادة)'},
    {'num': 47, 'name': 'سورة محمد (مقرر الشهادة)'},
    {'num': 18, 'name': 'سورة الكهف'},
    {'num': 36, 'name': 'سورة يس'},
    {'num': 55, 'name': 'سورة الرحمن'},
    {'num': 67, 'name': 'سورة الملك'},
  ];

  int _surahNum = 24;
  String _surahTitle = 'سورة النور';
  List<String> _ayahs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSurah(_surahNum);
  }

  Future<void> _loadSurah(int num) async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'mushaf_surah_$num';
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      final decoded = jsonDecode(cached) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _surahNum = num;
          _surahTitle = decoded['name']?.toString() ?? 'سورة $num';
          _ayahs = List<String>.from(decoded['ayahs'] ?? []);
          _loading = false;
        });
      }
      return;
    }
    try {
      final res = await http.get(Uri.parse('https://api.alquran.cloud/v1/surah/$num/quran-uthmani'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        final name = data['name']?.toString() ?? 'سورة $num';
        final ayahsList = (data['ayahs'] as List).map((a) => '${a['text']} ﴿${a['numberInSurah']}﴾').toList();
        await prefs.setString(cacheKey, jsonEncode({'name': name, 'ayahs': ayahsList}));
        if (mounted) {
          setState(() {
            _surahNum = num;
            _surahTitle = name;
            _ayahs = ayahsList;
            _loading = false;
          });
        }
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('المصحف الشريف — $_surahTitle')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: _featuredSurahs.map((s) {
                final num = s['num'] as int;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(s['name'].toString()),
                    selected: _surahNum == num,
                    onSelected: (_) => _loadSurah(num),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _ayahs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('تعذر تحميل السورة، تأكد من الاتصال بالإنترنت لأول مرة فقط.'),
                            const SizedBox(height: 10),
                            FilledButton(onPressed: () => _loadSurah(_surahNum), child: const Text('إعادة المحاولة')),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          if (_surahNum != 1 && _surahNum != 9)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 14),
                              child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                            ),
                          SelectableText(
                            _ayahs.join('  '),
                            textAlign: TextAlign.justify,
                            style: const TextStyle(fontSize: 21, height: 2.0, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _AyahAndSurahAudioScreen extends StatefulWidget {
  const _AyahAndSurahAudioScreen();

  @override
  State<_AyahAndSurahAudioScreen> createState() => _AyahAndSurahAudioScreenState();
}

class _AyahAndSurahAudioScreenState extends State<_AyahAndSurahAudioScreen> {
  final AudioPlayer _player = AudioPlayer();
  bool _loadingReciters = true;
  bool _isPlaying = false;
  int _selectedSurah = 24; // 24 = النور, 47 = محمد
  int _selectedReciterIdx = 0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  static const _recitersConfig = [
    {'name': 'الشيخ نورين محمد صديق', 'match': 'نورين', 'fallback': 'https://server16.mp3quran.net/n_sadiq/Rewayat-Hafs-A-n-Assem/'},
    {'name': 'الشيخ ناصر القطامي', 'match': 'القطامي', 'fallback': 'https://server6.mp3quran.net/qtm/'},
    {'name': 'الشيخ هيثم الدخين', 'match': 'الدخين', 'fallback': 'https://server16.mp3quran.net/h_dukhin/Rewayat-Hafs-A-n-Assem/'},
    {'name': 'الشيخ هزاع البلوشي', 'match': 'البلوشي', 'fallback': 'https://server11.mp3quran.net/hazza/'},
    {'name': 'الشيخ محمد أيوب', 'match': 'أيوب', 'fallback': 'https://server8.mp3quran.net/ayyub/'},
    {'name': 'الشيخ محمد صديق المنشاوي', 'match': 'المنشاوي', 'fallback': 'https://server10.mp3quran.net/minsh/'},
    {'name': 'الشيخ محمد اللحيدان', 'match': 'اللحيدان', 'fallback': 'https://server8.mp3quran.net/lhdan/'},
    {'name': 'الشيخ ياسر الدوسري', 'match': 'الدوسري', 'fallback': 'https://server11.mp3quran.net/yasser/'},
    {'name': 'الشيخ ماهر المعيقلي', 'match': 'المعيقلي', 'fallback': 'https://server12.mp3quran.net/maher/'},
    {'name': 'الشيخ مشاري العفاسي', 'match': 'العفاسي', 'fallback': 'https://server8.mp3quran.net/afs/'},
    {'name': 'الشيخ عبدالباسط عبدالصمد', 'match': 'عبدالباسط', 'fallback': 'https://server7.mp3quran.net/basit/'},
    {'name': 'الشيخ محمود خليل الحصري', 'match': 'الحصري', 'fallback': 'https://server13.mp3quran.net/husr/'},
    {'name': 'الشيخ فارس عباد', 'match': 'فارس', 'fallback': 'https://server8.mp3quran.net/frs_a/'},
    {'name': 'الشيخ إدريس أبكر', 'match': 'إدريس', 'fallback': 'https://server6.mp3quran.net/abkr/'},
    {'name': 'الشيخ بندر بليلة', 'match': 'بليلة', 'fallback': 'https://server6.mp3quran.net/balilah/'},
    {'name': 'الشيخ سعد الغامدي', 'match': 'الغامدي', 'fallback': 'https://server7.mp3quran.net/s_gmd/'},
  ];
  final Map<int, String> _resolvedServers = {};

  static const _ayahs = [
    {'ayah': '﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾', 'surah': 'سورة طه — الآية 114', 'reflection': 'استعن بالله قبل كل جلسة مذاكرة ليبارك لك في فهمك.'},
    {'ayah': '﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾', 'surah': 'سورة الشرح — الآية 6', 'reflection': 'اليسر ملازم للاجتهاد والصبر مهما طال المنهج.'},
  ];
  int _ayahIdx = 0;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((st) {
      if (mounted) setState(() => _isPlaying = st == PlayerState.playing);
    });
    _player.onPositionChanged.listen((d) {
      if (mounted) setState(() => _position = d);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _fetchReciterServers();
  }

  Future<void> _fetchReciterServers() async {
    try {
      final res = await http.get(Uri.parse('https://www.mp3quran.net/api/v3/reciters?language=ar')).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = (jsonDecode(res.body)['reciters'] as List?) ?? [];
        for (var i = 0; i < _recitersConfig.length; i++) {
          final kw = _recitersConfig[i]['match']!;
          for (final r in list) {
            final rName = r['name']?.toString() ?? '';
            if (rName.contains(kw)) {
              final moshaf = (r['moshaf'] as List?) ?? [];
              if (moshaf.isNotEmpty) {
                final srv = moshaf.first['server']?.toString() ?? '';
                if (srv.isNotEmpty) {
                  _resolvedServers[i] = srv.endsWith('/') ? srv : '$srv/';
                  break;
                }
              }
            }
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingReciters = false);
  }

  Future<void> _playCurrent() async {
    final base = _resolvedServers[_selectedReciterIdx] ?? _recitersConfig[_selectedReciterIdx]['fallback']!;
    final surahFile = '${_selectedSurah.toString().padLeft(3, '0')}.mp3';
    final url = '$base$surahFile';
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تشغيل التلاوة، تأكد من الاتصال بالإنترنت')));
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _ayahs[_ayahIdx];
    final reciterName = _recitersConfig[_selectedReciterIdx]['name']!;
    return Scaffold(
      appBar: AppBar(title: const Text('آية وأثر — تلاوة النور ومحمد')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(item['ayah']!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(item['surah']!, style: const TextStyle(color: Colors.amberAccent, fontSize: 12.5)),
                const SizedBox(height: 10),
                Text(item['reflection']!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
                TextButton(
                  onPressed: () => setState(() => _ayahIdx = (_ayahIdx + 1) % _ayahs.length),
                  child: const Text('تبديل الآية', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('استمع لسورتي النور ومحمد كاملتين', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 24, label: Text('سورة النور كاملة')),
              ButtonSegment(value: 47, label: Text('سورة محمد كاملة')),
            ],
            selected: {_selectedSurah},
            onSelectionChanged: (v) {
              setState(() => _selectedSurah = v.first);
              if (_isPlaying) _playCurrent();
            },
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: DarbTheme.primaryBlue,
                        child: IconButton(
                          icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
                          onPressed: () => _isPlaying ? _player.pause() : _playCurrent(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_selectedSurah == 24 ? 'سورة النور' : 'سورة محمد', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(reciterName, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                      if (_loadingReciters) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ),
                  if (_duration.inSeconds > 0)
                    Slider(
                      value: _position.inSeconds.toDouble().clamp(0, _duration.inSeconds.toDouble()),
                      max: _duration.inSeconds.toDouble(),
                      onChanged: (v) => _player.seek(Duration(seconds: v.toInt())),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text('اختر القارئ:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          ...List.generate(_recitersConfig.length, (i) {
            final sel = _selectedReciterIdx == i;
            return Card(
              color: sel ? DarbTheme.primaryBlue.withValues(alpha: 0.12) : null,
              child: ListTile(
                leading: Icon(Icons.record_voice_over_rounded, color: sel ? DarbTheme.primaryBlue : Colors.grey),
                title: Text(_recitersConfig[i]['name']!, style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                trailing: Icon(sel && _isPlaying ? Icons.graphic_eq_rounded : Icons.play_circle_outline_rounded, color: DarbTheme.primaryBlue),
                onTap: () {
                  setState(() => _selectedReciterIdx = i);
                  _playCurrent();
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AdhkarScreen extends StatefulWidget {
  const _AdhkarScreen();

  @override
  State<_AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<_AdhkarScreen> {
  final List<Map<String, dynamic>> _adhkar = [
    {'text': 'آية الكرسي: ﴿اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ...﴾', 'target': 1, 'count': 0},
    {'text': 'سورة الإخلاص + المعوذتين (الفلق والناس)', 'target': 3, 'count': 0},
    {'text': 'سيد الاستغفار: اللهم أنت ربي لا إله إلا أنت خلقتني وأنا عبدك...', 'target': 1, 'count': 0},
    {'text': 'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له', 'target': 1, 'count': 0},
    {'text': 'بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم', 'target': 3, 'count': 0},
    {'text': 'رضيت بالله رباً، وبالإسلام ديناً، وبمحمد ﷺ نبياً', 'target': 3, 'count': 0},
    {'text': 'يا حي يا قيوم برحمتك أستغيث، أصلح لي شأني كله ولا تكلني إلى نفسي طرفة عين', 'target': 1, 'count': 0},
    {'text': 'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم', 'target': 7, 'count': 0},
    {'text': 'سبحان الله وبحمده، عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته', 'target': 3, 'count': 0},
    {'text': 'سبحان الله وبحمده', 'target': 100, 'count': 0},
    {'text': 'أستغفر الله وأتوب إليه', 'target': 100, 'count': 0},
    {'text': 'اللهم صلّ وسلّم على نبينا محمد', 'target': 10, 'count': 0},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أذكار المسلم الكاملة')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _adhkar.length,
        itemBuilder: (_, i) {
          final item = _adhkar[i];
          final count = item['count'] as int;
          final target = item['target'] as int;
          final done = count >= target;
          return Card(
            color: done ? Colors.green.withValues(alpha: 0.1) : null,
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  if (count < target) item['count'] = count + 1;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['text'].toString(), style: const TextStyle(fontSize: 15.5, height: 1.6, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Chip(label: Text('$count / $target')),
                        const Spacer(),
                        Text(done ? 'تم بحمد الله ✓' : 'اضغط للذكر', style: TextStyle(color: done ? Colors.green : DarbTheme.primaryBlue, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TasbihScreen extends StatefulWidget {
  const _TasbihScreen();

  @override
  State<_TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<_TasbihScreen> {
  int _count = 0;
  int _target = 33;
  String _dhikr = 'سبحان الله';
  static const _options = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'سبحان الله وبحمده',
    'سبحان الله العظيم',
    'لا حول ولا قوة إلا بالله',
    'اللهم صلّ على محمد',
    'حسبنا الله ونعم الوكيل',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المسبحة الإلكترونية')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: _options.map((d) => ChoiceChip(
                  label: Text(d, style: const TextStyle(fontSize: 12)),
                  selected: _dhikr == d,
                  onSelected: (_) => setState(() => _dhikr = d),
                )).toList(),
              ),
              const SizedBox(height: 16),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 33, label: Text('33')),
                  ButtonSegment(value: 100, label: Text('100')),
                  ButtonSegment(value: 0, label: Text('مفتوح')),
                ],
                selected: {_target},
                onSelectionChanged: (v) => setState(() => _target = v.first),
              ),
              const SizedBox(height: 22),
              Text(_dhikr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  setState(() => _count++);
                },
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
                    boxShadow: [BoxShadow(color: DarbTheme.primaryBlue.withValues(alpha: 0.35), blurRadius: 20)],
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$_count', style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w900)),
                      if (_target > 0) Text('من $_target', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => setState(() => _count = 0),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تصفير العدّاد'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeforeStudyDuasScreen extends StatelessWidget {
  const _BeforeStudyDuasScreen();

  static const _duas = [
    {'title': 'دعاء بدء المذاكرة والفهم', 'text': 'اللهم لا سهل إلا ما جعلته سهلاً، وأنت تجعل الحزن إذا شئت سهلاً.'},
    {'title': 'دعاء طلب العلم النافع', 'text': 'اللهم انفعني بما علمتني، وعلّمني ما ينفعني، وزدني علماً.'},
    {'title': 'دعاء التوفيق وتثبيت الحفظ', 'text': 'اللهم إني أستودعك ما قرأت وما حفظت وما تعلّمت، فردّه إليّ عند حاجتي إليه، إنك على كل شيء قدير.'},
    {'title': 'دعاء عند الصعوبة والامتحان', 'text': 'ربّ اشرح لي صدري، ويسّر لي أمري، واحلل عقدةً من لساني يفقهوا قولي.'},
  ];

  static const _tips = [
    'ابدأ بالبسملة واستحضر نية طلب العلم تقرّباً إلى الله.',
    'ابتعد عن الهاتف والإشعارات وجهّز مكاناً مرتباً وجيد الإضاءة.',
    'قسّم وقتك بنظام 25–40 دقيقة تركيز ثم 5 دقائق راحة.',
    'اربط الحفظ بالفهم والكتابة وحل التمارين العملية.',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ما يلزمك قبل المذاكرة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('الأدعية والأذكار المأثورة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 10),
          ..._duas.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d['title']!, style: const TextStyle(fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
                      const SizedBox(height: 6),
                      Text(d['text']!, style: const TextStyle(fontSize: 15, height: 1.7)),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 14),
          const Text('آداب ونصائح قبل البدء', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: DarbTheme.primaryBlue)),
          const SizedBox(height: 8),
          ..._tips.map((t) => Card(
                child: ListTile(
                  leading: const Icon(Icons.check_circle_rounded, color: Colors.green),
                  title: Text(t, style: const TextStyle(fontSize: 14)),
                ),
              )),
        ],
      ),
    );
  }
}

class _SelfAccountabilityScreen extends StatefulWidget {
  const _SelfAccountabilityScreen();

  @override
  State<_SelfAccountabilityScreen> createState() => _SelfAccountabilityScreenState();
}

class _SelfAccountabilityScreenState extends State<_SelfAccountabilityScreen> {
  static const _items = [
    'أدّيت الصلوات الخمس في وقتها',
    'قرأت وردي اليومي من القرآن الكريم',
    'أتممت أذكار الصباح والمساء',
    'بررت والديّ ودعوت لهما',
    'التزمت بجدول المذاكرة دون تسويف',
    'حفظت لساني ووقتي عمّا لا ينفع',
  ];
  final List<bool> _checks = List.filled(6, false);

  @override
  Widget build(BuildContext context) {
    final done = _checks.where((e) => e).length;
    return Scaffold(
      appBar: AppBar(title: const Text('حاسب نفسك')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check_rounded, color: Colors.teal, size: 34),
              title: Text('تقييمك اليوم: $done من ${_items.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('«حاسبوا أنفسكم قبل أن تحاسبوا»'),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_items.length, (i) => Card(child: CheckboxListTile(value: _checks[i], title: Text(_items[i]), onChanged: (v) => setState(() => _checks[i] = v ?? false)))),
        ],
      ),
    );
  }
}

class _ExpenseTrackerScreen extends StatefulWidget {
  const _ExpenseTrackerScreen();

  @override
  State<_ExpenseTrackerScreen> createState() => _ExpenseTrackerScreenState();
}

class _ExpenseTrackerScreenState extends State<_ExpenseTrackerScreen> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final List<Map<String, dynamic>> _items = [];

  @override
  Widget build(BuildContext context) {
    final total = _items.fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
    return Scaffold(
      appBar: AppBar(title: const Text('مصروفي')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              color: Colors.amber.withValues(alpha: 0.14),
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_rounded, color: Colors.amber),
                title: const Text('إجمالي المصروفات المسجلة'),
                trailing: Text('${total.toStringAsFixed(0)} ج.س', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(flex: 2, child: TextField(controller: _titleCtrl, decoration: const InputDecoration(hintText: 'البند', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'المبلغ', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final a = double.tryParse(_amountCtrl.text.trim()) ?? 0;
                    if (_titleCtrl.text.trim().isEmpty || a <= 0) return;
                    setState(() {
                      _items.insert(0, {'title': _titleCtrl.text.trim(), 'amount': a});
                      _titleCtrl.clear();
                      _amountCtrl.clear();
                    });
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(_items[i]['title'].toString()),
                  trailing: Text('${_items[i]['amount']} ج.س', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateJournalScreen extends StatefulWidget {
  const _PrivateJournalScreen();

  @override
  State<_PrivateJournalScreen> createState() => _PrivateJournalScreenState();
}

class _PrivateJournalScreenState extends State<_PrivateJournalScreen> {
  final _ctrl = TextEditingController();
  final List<String> _entries = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فضفضة — مساحتك الآمنة')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _ctrl, maxLines: 3, decoration: const InputDecoration(hintText: 'اكتب ما في خاطرك بحرية...', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (_ctrl.text.trim().isEmpty) return;
                  setState(() {
                    _entries.insert(0, _ctrl.text.trim());
                    _ctrl.clear();
                  });
                },
                child: const Text('حفظ في مذكرتي'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _entries.length,
                itemBuilder: (_, i) => Card(child: ListTile(title: Text(_entries[i]))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MutashabihatScreen extends StatelessWidget {
  const _MutashabihatScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المتشابهات في القرآن الكريم')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              title: Text('فبأي آلاء ربكما تكذبان', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('سورة الرحمن — تكررت 31 مرة بعد مشاهد النعم والعذاب.'),
            ),
          ),
          Card(
            child: ListTile(
              title: Text('أولئك على هدىً من ربهم', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('سورة البقرة (5) وسورة لقمان (5) بنفس اللفظ.'),
            ),
          ),
        ],
      ),
    );
  }
}
