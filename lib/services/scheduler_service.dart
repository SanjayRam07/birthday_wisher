import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'messaging_service.dart';
import 'database_service.dart';

class SchedulerService {
  static final SchedulerService _instance = SchedulerService._internal();
  factory SchedulerService() => _instance;
  SchedulerService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const String _dailySMSChannelId = 'daily_birthday_sms';
  static const String _dailySMSChannelName = 'Daily Birthday SMS';

  /// Initialize scheduler (call this once in main.dart)
  Future<void> init() async {
    await _setupDailyBirthdaySMSSchedule();
  }

  /// Setup daily SMS schedule at 7:00 AM
  Future<void> _setupDailyBirthdaySMSSchedule() async {
    try {
      // Get tomorrow's 7 AM time
      final now = DateTime.now();
      var scheduledTime = DateTime(now.year, now.month, now.day, 7, 0);

      // If it's already past 7 AM today, schedule for tomorrow
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);

      // Schedule daily SMS at 7 AM using repeatDailyAtTime
      await _notifications.zonedSchedule(
        9999, // Unique ID for this scheduled task
        '🎉 Birthday Reminder',
        'Sending birthday wishes...',
        tzScheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _dailySMSChannelId,
            _dailySMSChannelName,
            channelDescription: 'Automatic SMS sent to birthday people at 7 AM',
            importance: Importance.low,
            priority: Priority.low,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: AndroidScheduleMode.exact,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      debugPrint(
          'Daily SMS scheduler setup for 7:00 AM. Next run: ${tzScheduledTime.toLocal()}');
    } catch (e) {
      debugPrint('Error setting up daily SMS scheduler: $e');
    }
  }

  /// Send SMS to all birthday people today (called at 7 AM)
  Future<void> sendDailyBirthdaySMS() async {
    try {
      final birthdays = await DatabaseService().getAllBirthdays();
      final now = DateTime.now();

      // Filter to only today's birthdays
      final todayBirthdays = birthdays.where((person) {
        final birthDate = DateTime.parse(person.birthDate);
        return now.month == birthDate.month && now.day == birthDate.day;
      }).toList();

      if (todayBirthdays.isEmpty) {
        debugPrint('No birthdays today, skipping SMS automation');
        return;
      }

      final messagingService = MessagingService();
      int successCount = 0;
      int failureCount = 0;

      debugPrint(
          'Sending automatic SMS to ${todayBirthdays.length} birthday person(s)...');

      for (final person in todayBirthdays) {
        try {
          if (person.phoneNumber.isNotEmpty) {
            await messagingService.sendSMS(person.phoneNumber, person.message);
            successCount++;
            debugPrint('✓ SMS sent to ${person.name}');
          }
        } catch (e) {
          failureCount++;
          debugPrint('✗ Failed to send SMS to ${person.name}: $e');
        }
      }

      debugPrint(
          'SMS Automation Complete: $successCount sent, $failureCount failed');

      // Show notification summary
      await _notifications.show(
        9998,
        '📱 SMS Sent!',
        'Sent $successCount birthday wishes today!',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _dailySMSChannelId,
            _dailySMSChannelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Error in sendDailyBirthdaySMS: $e');
    }
  }

  /// Manual trigger for testing (not for production)
  Future<void> testSendBirthdaySMS() async {
    debugPrint('TEST: Manually triggering SMS automation...');
    await sendDailyBirthdaySMS();
  }

  /// Cancel the daily SMS scheduler
  Future<void> cancelDailySchedule() async {
    try {
      await _notifications.cancel(9999);
      debugPrint('Daily SMS scheduler cancelled');
    } catch (e) {
      debugPrint('Error cancelling daily SMS scheduler: $e');
    }
  }

  /// Check if scheduler is active
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
}
