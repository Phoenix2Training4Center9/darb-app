import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);
    _ready = true;
  }

  static Future<void> requestPermission() async {
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> showSessionReminderNow(String subjectName) async {
    await requestPermission();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'darb_study_reminders',
        'تذكيرات المذاكرة',
        channelDescription: 'تنبيهات جلسات المذاكرة في منصة دَرْب',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      1001,
      'دَرْب | حان وقت المذاكرة',
      'بدأت جلسة: $subjectName — بالتوفيق!',
      details,
    );
  }

  static Future<void> scheduleDailyReminder(int hour, int minute, String subjectHint) async {
    await requestPermission();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'darb_study_reminders',
        'تذكيرات المذاكرة',
        channelDescription: 'تذكير المذاكرة اليومي في منصة دَرْب',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.zonedSchedule(
      1002,
      'دَرْب | تذكير المذاكرة اليومي',
      'حان موعد جلستك اليومية: $subjectHint',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> scheduleFajrSmartAlarm(int hour, int minute, String title) async {
    await requestPermission();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'darb_smart_alarm',
        'منبه الفجر والمذاكرة الذكي',
        channelDescription: 'تنبيهات منبه الفجر والاستيقاظ المبكر في منصة دَرْب',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
      ),
    );
    await _plugin.zonedSchedule(
      2001,
      'دَرْب | منبه الاستيقاظ الذكي ⏰',
      title,
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelSmartAlarm() async {
    await init();
    await _plugin.cancel(2001);
  }

  static Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
