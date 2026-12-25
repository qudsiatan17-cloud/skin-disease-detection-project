import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Re-scan reminders as local notifications (no internet needed).
///
/// A reminder is scheduled a number of days from now. Because we only add a
/// duration to "now", UTC is enough and no local time-zone lookup is needed.
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const int _reminderId = 1001;
  static const int _testId = 1002;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'rescan_reminders',
      'Re-scan reminders',
      channelDescription: 'Reminders to photograph a skin spot again',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  /// Asks for notification permission (Android 13+). Returns true if allowed.
  Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Schedules the re-scan reminder [days] from now. Replaces an older one.
  Future<DateTime> scheduleInDays(
    int days, {
    required String title,
    required String body,
  }) async {
    await init();
    final when = tz.TZDateTime.now(tz.UTC).add(Duration(days: days));
    await _plugin.zonedSchedule(
      id: _reminderId,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return DateTime.now().add(Duration(days: days));
  }

  Future<void> cancel() async {
    await init();
    await _plugin.cancel(id: _reminderId);
  }

  /// Shows a notification right now (to demo the feature).
  Future<void> showTest({required String title, required String body}) async {
    await init();
    await _plugin.show(
      id: _testId,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }
}
