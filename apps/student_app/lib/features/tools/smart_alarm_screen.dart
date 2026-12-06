import 'package:audioplayers/audioplayers.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/theme/darb_theme.dart';

class SmartAlarmScreen extends StatefulWidget {
  const SmartAlarmScreen({super.key});

  @override
  State<SmartAlarmScreen> createState() => _SmartAlarmScreenState();
}

class _SmartAlarmScreenState extends State<SmartAlarmScreen> {
  TimeOfDay _fajrTime = const TimeOfDay(hour: 4, minute: 45);
  int _beforeFajrMinutes = 60; // 30, 60, 90, 120
  String _city = 'الخرطوم';
  String _challengeType = 'math';
  String _soundKey = 'alarm_chime';
  final AudioPlayer _previewPlayer = AudioPlayer();
  static const _tones = [('alarm_chime', 'رنين صافي (بدون موسيقى)'), ('alarm_bell', 'جرس تنبيه كلاسيكي'), ('alarm_pulse', 'نبض رقمي واضح')];
  bool _alarmEnabled = false;

  static const _sudanCities = <String, TimeOfDay>{
    'الخرطوم': TimeOfDay(hour: 4, minute: 48),
    'بورتسودان': TimeOfDay(hour: 4, minute: 28),
    'ود مدني': TimeOfDay(hour: 4, minute: 45),
    'الأبيض': TimeOfDay(hour: 4, minute: 58),
    'عطبرة': TimeOfDay(hour: 4, minute: 42),
    'نيالا': TimeOfDay(hour: 5, minute: 12),
    'كسلا': TimeOfDay(hour: 4, minute: 33),
  };

  @override
  void initState() {
    super.initState();
    _alarmPlayer.setReleaseMode(ReleaseMode.loop);
    _alarmPlayer.play(AssetSource('audio/${widget.soundKey}.wav'));
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _fajrTime = TimeOfDay(
          hour: p.getInt('alarm_fajr_h') ?? 4,
          minute: p.getInt('alarm_fajr_m') ?? 48,
        );
        _beforeFajrMinutes = p.getInt('alarm_before_fajr') ?? 60;
        _city = p.getString('alarm_city') ?? 'الخرطوم';
        _challengeType = p.getString('alarm_challenge') ?? 'math';
        _soundKey = p.getString('alarm_sound') ?? 'alarm_chime';
        _alarmEnabled = p.getBool('alarm_enabled') ?? false;
      });
    }
  }

  TimeOfDay get _computedAlarmTime {
    final total = (_fajrTime.hour * 60 + _fajrTime.minute) - _beforeFajrMinutes;
    final wrapped = (total % 1440 + 1440) % 1440;
    return TimeOfDay(hour: wrapped ~/ 60, minute: wrapped % 60);
  }

  Future<void> _saveAndSchedule(bool enable) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('alarm_fajr_h', _fajrTime.hour);
    await p.setInt('alarm_fajr_m', _fajrTime.minute);
    await p.setInt('alarm_before_fajr', _beforeFajrMinutes);
    await p.setString('alarm_city', _city);
    await p.setString('alarm_challenge', _challengeType);
    await p.setString('alarm_sound', _soundKey);
    await p.setBool('alarm_enabled', enable);
    setState(() => _alarmEnabled = enable);

    if (enable) {
      final t = _computedAlarmTime;
      final challengeLabel = _challengeType == 'math'
          ? 'حل مسألة رياضية'
          : (_challengeType == 'walk' ? 'المشي 10 أمتار' : 'النهوض والجلوس');
      await NotificationService.scheduleFajrSmartAlarm(
        t.hour,
        t.minute,
        'حان وقت المذاكرة قبل الفجر! التحدي المطلوب للإغلاق: $challengeLabel',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم ضبط المنبه الساعة ${t.format(context)} (قبل الفجر بـ $_beforeFajrMinutes دقيقة)')),
        );
      }
    } else {
      await NotificationService.cancelSmartAlarm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إيقاف منبه الفجر')));
      }
    }
  }

  @override
  void dispose() {
    _alarmPlayer.stop();
    _alarmPlayer.dispose();
    _previewPlayer.dispose();
    super.dispose();
  }

  Future<void> _previewTone(String key) async {
    await _previewPlayer.stop();
    await _previewPlayer.play(AssetSource('audio/$key.wav'));
  }

  void _launchChallengeTest() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _AlarmChallengeLockScreen(challengeType: _challengeType, soundKey: _soundKey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alarmTime = _computedAlarmTime;
    return Scaffold(
      appBar: AppBar(title: const Text('منبه الفجر والمذاكرة الذكي')),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.alarm_on_rounded, color: Colors.white, size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('موعد رنين المنبه', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          Text(
                            alarmTime.format(context),
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _alarmEnabled,
                      activeThumbColor: Colors.amberAccent,
                      onChanged: (v) => _saveAndSchedule(v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'قبل صلاة الفجر (${_fajrTime.format(context)}) بـ $_beforeFajrMinutes دقيقة • $_city',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('1. ضبط وقت صلاة الفجر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _sudanCities.containsKey(_city) ? _city : 'الخرطوم',
                    decoration: const InputDecoration(labelText: 'المدينة في السودان', border: OutlineInputBorder(), isDense: true),
                    items: _sudanCities.keys.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _city = val;
                          _fajrTime = _sudanCities[val]!;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.wb_twilight_rounded, color: DarbTheme.primaryBlue),
                    title: Text('وقت أذان الفجر: ${_fajrTime.format(context)}'),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: context, initialTime: _fajrTime);
                        if (picked != null) setState(() => _fajrTime = picked);
                      },
                      child: const Text('تعديل يدوي'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('2. الاستيقاظ قبل الفجر بـ:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _offsetChip(30, '30 دقيقة'),
                      _offsetChip(60, 'ساعة واحدة'),
                      _offsetChip(90, 'ساعة ونصف'),
                      _offsetChip(120, 'ساعتان'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('3. تحدي إغلاق المنبه (يمنع الغفوة والإغلاق حتى تنجح)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  RadioListTile<String>(
                    value: 'math',
                    groupValue: _challengeType,
                    title: const Text('حل مسألة رياضية'),
                    subtitle: const Text('تحدي حسابي ذكي لتنشيط العقل فوراً'),
                    onChanged: (v) => setState(() => _challengeType = v!),
                  ),
                  RadioListTile<String>(
                    value: 'walk',
                    groupValue: _challengeType,
                    title: const Text('المشي بالهاتف (5 – 10 أمتار)'),
                    subtitle: const Text('يستخدم حساس الحركة لرصد خطواتك حتى تبتعد عن السرير'),
                    onChanged: (v) => setState(() => _challengeType = v!),
                  ),
                  RadioListTile<String>(
                    value: 'stand',
                    groupValue: _challengeType,
                    title: const Text('تحدي القيام والجلوس (5 مرات)'),
                    subtitle: const Text('يرصد حركة النهوض والجلوس بالهاتف لإيقاظ الجسم'),
                    onChanged: (v) => setState(() => _challengeType = v!),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => _saveAndSchedule(true),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('حفظ وتفعيل المنبه الذكي', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _launchChallengeTest,
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: const Text('تجربة تحدي إغلاق المنبه الآن'),
          ),
        ],
      ),
    );
  }

  Widget _offsetChip(int mins, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _beforeFajrMinutes == mins,
      onSelected: (_) => setState(() => _beforeFajrMinutes = mins),
    );
  }
}

class _AlarmChallengeLockScreen extends StatefulWidget {
  final String challengeType;
  final String soundKey;
  const _AlarmChallengeLockScreen({required this.challengeType, this.soundKey = 'alarm_chime'});

  @override
  State<_AlarmChallengeLockScreen> createState() => _AlarmChallengeLockScreenState();
}

class _AlarmChallengeLockScreenState extends State<_AlarmChallengeLockScreen> {
  final AudioPlayer _alarmPlayer = AudioPlayer();
  late int _a, _b, _c, _expected;
  final _ansCtrl = TextEditingController();
  String? _errorMsg;

  StreamSubscription<AccelerometerEvent>? _accelSub;
  int _progressCount = 0;
  int get _targetCount => widget.challengeType == 'walk' ? 12 : 5;
  DateTime _lastPeak = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _pulseTimer;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _alarmPlayer.setReleaseMode(ReleaseMode.loop);
    _alarmPlayer.play(AssetSource('audio/${widget.soundKey}.wav'));
    final rnd = Random();
    _a = 12 + rnd.nextInt(18);
    _b = 4 + rnd.nextInt(9);
    _c = 7 + rnd.nextInt(15);
    _expected = (_a * _b) + _c;

    if (widget.challengeType != 'math') {
      _accelSub = accelerometerEventStream().listen((ev) {
        if (_unlocked) return;
        final mag = sqrt(ev.x * ev.x + ev.y * ev.y + ev.z * ev.z);
        final threshold = widget.challengeType == 'walk' ? 12.8 : 14.5;
        final cooldownMs = widget.challengeType == 'walk' ? 420 : 900;
        final now = DateTime.now();
        if (mag > threshold && now.difference(_lastPeak).inMilliseconds > cooldownMs) {
          _lastPeak = now;
          setState(() {
            _progressCount++;
            if (_progressCount >= _targetCount) {
              _unlocked = true;
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _alarmPlayer.stop();
    _alarmPlayer.dispose();
    _accelSub?.cancel();
    _pulseTimer?.cancel();
    _ansCtrl.dispose();
    super.dispose();
  }

  void _checkMath() {
    final val = int.tryParse(_ansCtrl.text.trim());
    if (val == _expected) {
      setState(() {
        _unlocked = true;
        _errorMsg = null;
      });
    } else {
      setState(() => _errorMsg = 'إجابة غير صحيحة، حاول مرة أخرى!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _unlocked,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E233A),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.alarm_rounded, color: Colors.amberAccent, size: 72),
                const SizedBox(height: 14),
                const Text(
                  'منبه دَرْب الذكي — حان وقت الفجر والمذاكرة!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'لا يمكن الإغلاق أو الغفوة إلا بعد إتمام التحدي',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 28),
                if (_unlocked)
                  Column(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 64),
                      const SizedBox(height: 10),
                      const Text('أحسنت! تم إيقاف المنبه بنجاح.', style: TextStyle(color: Colors.greenAccent, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 18),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14)),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('إغلاق المنبه والبدء', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  )
                else if (widget.challengeType == 'math')
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Text('احسب الناتج: ($_a × $_b) + $_c = ؟', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _ansCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: 'أدخل الناتج هنا',
                              errorText: _errorMsg,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: DarbTheme.primaryBlue),
                              onPressed: _checkMath,
                              child: const Text('تحقق وأوقف المنبه'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            widget.challengeType == 'walk' ? Icons.directions_walk_rounded : Icons.accessibility_new_rounded,
                            size: 54,
                            color: DarbTheme.primaryBlue,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.challengeType == 'walk'
                                ? 'امشِ بالهاتف مسافة 5 إلى 10 أمتار'
                                : 'قم واجلس بالهاتف 5 مرات متتالية',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: (_progressCount / _targetCount).clamp(0.0, 1.0),
                            minHeight: 12,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: 10),
                          Text('التقدّم: $_progressCount / $_targetCount', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
