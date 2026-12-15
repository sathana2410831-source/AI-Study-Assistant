import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
  NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  // ============================================================
  // INITIALIZE NOTIFICATIONS
  // ============================================================

  Future<void> initialize() async {
    // Initialize timezone database
    tz.initializeTimeZones();

    // Get the device's timezone
    final TimezoneInfo timezoneInfo =
    await FlutterTimezone.getLocalTimezone();

    // flutter_timezone 5.x uses "identifier"
    tz.setLocalLocation(
      tz.getLocation(timezoneInfo.identifier),
    );

    // Android initialization
    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
    InitializationSettings(
      android: androidSettings,
    );

    // flutter_local_notifications 22.x uses named "settings"
    await _notifications.initialize(
      settings: initializationSettings,
    );

    // Android notification permissions
    final AndroidFlutterLocalNotificationsPlugin?
    androidPlugin =
    _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // Request notification permission
    await androidPlugin?.requestNotificationsPermission();

    // Request exact alarm permission
    await androidPlugin?.requestExactAlarmsPermission();
  }

  // ============================================================
  // SCHEDULE STUDY REMINDER
  // ============================================================

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
  }) async {
    // Convert DateTime to timezone-aware TZDateTime
    final tz.TZDateTime scheduledDate =
    tz.TZDateTime.from(
      dateTime,
      tz.local,
    );

    // Notification channel
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'study_reminders',
      'Study Reminders',
      channelDescription:
      'Notifications for study reminders',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails notificationDetails =
    NotificationDetails(
      android: androidDetails,
    );

    // flutter_local_notifications 22.x uses named arguments
    await _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode:
      AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // ============================================================
  // CANCEL ONE REMINDER
  // ============================================================

  Future<void> cancelReminder(int id) async {
    await _notifications.cancel(
      id: id,
    );
  }

  // ============================================================
  // CANCEL ALL REMINDERS
  // ============================================================

  Future<void> cancelAllReminders() async {
    await _notifications.cancelAll();
  }
}