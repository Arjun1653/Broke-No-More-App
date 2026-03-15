import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _dailyId = 1;
  static const _weeklyId = 2;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
    );

    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();

    _initialized = true;
    await _scheduleAll();
  }

  Future<void> _scheduleAll() async {
    await _scheduleDailyReminder();
    await _scheduleWeeklySummary();
  }

  Future<void> _scheduleDailyReminder() async {
    try {
      await _plugin.cancel(_dailyId);

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, 22, 0);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        _dailyId,
        '🦉 Paisa is watching...',
        'No expenses logged today. Did you spend nothing? Really?',
        scheduled,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily Reminder',
            channelDescription: 'Reminds you to log expenses',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  Future<void> _scheduleWeeklySummary() async {
    try {
      await _plugin.cancel(_weeklyId);

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, 22, 0);
      while (scheduled.weekday != DateTime.sunday || scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        _weeklyId,
        '📊 Weekly Spending Report',
        'Your week is done. Check out where your money went!',
        scheduled,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'weekly_summary',
            'Weekly Summary',
            channelDescription: 'Weekly spending summary',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  Future<void> onExpenseAdded() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString('last_expense_date', today);
    await _plugin.cancel(_dailyId);
    await _scheduleDailyReminder();
  }

  Future<bool> shouldRemindToday() async {
    final prefs = await SharedPreferences.getInstance();
    final lastDate = prefs.getString('last_expense_date') ?? '';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return lastDate != today;
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
