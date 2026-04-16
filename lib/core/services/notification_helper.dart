import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../../domain/model/habit.dart';

enum NotificationChannel {
  habitReminders,
  achievements,
  syncStatus,
  mood,
}

class NotificationHelper {
  static final NotificationHelper _instance = NotificationHelper._internal();
  factory NotificationHelper() => _instance;
  NotificationHelper._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  
  bool _isInitialized = false;
  int _syncRetryCount = 0;

  Future<void> initialize() async {
    if (_isInitialized) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _createNotificationChannels();

    _isInitialized = true;
  }

  Future<void> _createNotificationChannels() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'habit_reminders',
        'Habit Reminders',
        description: 'Notifications for habit reminders',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'achievements',
        'Achievements',
        description: 'Notifications for achievements',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'sync_status',
        'Sync Status',
        description: 'Notifications for sync status',
        importance: Importance.low,
        playSound: false,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'mood',
        'Mood',
        description: 'Notifications for mood tracking',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );
  }

  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
  }

  Future<void> showDailyHabitReminder({
    required int habitsCount,
    required List<String> habitNames,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('open', 'Open App'),
        AndroidNotificationAction('view', 'View Habits'),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    String body = 'You have $habitsCount habits to complete today';
    if (habitNames.isNotEmpty) {
      final remaining = habitNames.take(3).join(', ');
      body += '\n$remaining${habitNames.length > 3 ? '...' : ''}';
    }

    await _notifications.show(
      1000,
      'Time to build your habits! 🌟',
      body,
      details,
      payload: 'daily_reminder',
    );
  }

  Future<void> showEveningNudge({
    required int remainingCount,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('complete', 'Complete Now'),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      1001,
      "Don't break your streak! 🔥",
      '$remainingCount habits remaining today — keep going!',
      details,
      payload: 'evening_nudge',
    );
  }

  Future<void> showStreakRiskAlert({
    required int currentStreak,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      1002,
      'Your $currentStreak-day streak is at risk! 🚨',
      'Complete at least one habit to keep your streak',
      details,
      payload: 'streak_risk',
    );
  }

  Future<void> showMoodReminder() async {
    const androidDetails = AndroidNotificationDetails(
      'mood',
      'Mood',
      channelDescription: 'Notifications for mood tracking',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('log_mood', 'Log Mood'),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      1003,
      'How was your day? 🌙',
      'Take a moment to log your mood',
      details,
      payload: 'mood_reminder',
    );
  }

  Future<void> showAchievementUnlocked({
    required String title,
    required String description,
    required String emoji,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'achievements',
      'Achievements',
      channelDescription: 'Notifications for achievements',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(''),
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      2000,
      '🏆 Achievement Unlocked!',
      '$emoji $title\n$description',
      details,
      payload: 'achievement',
    );
  }

  Future<void> showLevelUp({
    required int newLevel,
    required String levelName,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'achievements',
      'Achievements',
      channelDescription: 'Notifications for achievements',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      2001,
      '⬆️ Level Up! Congratulations!',
      'You reached $levelName! Keep it up!',
      details,
      payload: 'level_up',
    );
  }

  Future<void> showSyncFailed() async {
    _syncRetryCount++;
    if (_syncRetryCount < 3) return;

    const androidDetails = AndroidNotificationDetails(
      'sync_status',
      'Sync Status',
      channelDescription: 'Notifications for sync status',
      importance: Importance.low,
      priority: Priority.low,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('retry', 'Retry'),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      3000,
      'Sync issue detected',
      'Your habits are saved locally. Tap to retry.',
      details,
      payload: 'sync_failed',
    );
  }

  void resetSyncRetryCount() {
    _syncRetryCount = 0;
  }

  Future<void> showSyncSuccess() async {
    resetSyncRetryCount();
    
    const androidDetails = AndroidNotificationDetails(
      'sync_status',
      'Sync Status',
      channelDescription: 'Notifications for sync status',
      importance: Importance.low,
      priority: Priority.low,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      3001,
      '🔄 Sync Complete',
      'Your data has been backed up to Google Sheets.',
      details,
      payload: 'sync_success',
    );
  }

  Future<void> showWeeklySummary({
    required int habitsCompleted,
    required int bestStreak,
    required int xpEarned,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'achievements',
      'Achievements',
      channelDescription: 'Notifications for achievements',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('view_report', 'View Report'),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      4000,
      '📊 Your week at a glance',
      '$habitsCompleted habits completed · $bestStreak-day streak · $xpEarned XP earned',
      details,
      payload: 'weekly_summary',
    );
  }

  Future<void> showHabitCompleted({
    required String habitName,
    required int xpEarned,
    required int streak,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    String body = '+$xpEarned XP earned!';
    if (streak > 1) {
      body += ' 🔥 $streak day streak!';
    }

    await _notifications.show(
      habitName.hashCode,
      '✅ $habitName completed!',
      body,
      details,
    );
  }

  Future<void> showAllHabitsCompleted({
    required int totalCompleted,
    required int totalXP,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'achievements',
      'Achievements',
      channelDescription: 'Notifications for achievements',
      importance: Importance.max,
      priority: Priority.max,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      5000,
      '🎉 All habits completed!',
      'Great job! You completed $totalCompleted habits and earned $totalXP XP today!',
      details,
    );
  }

  Future<void> scheduleHabitReminder({
    required Habit habit,
    required DateTime scheduledTime,
  }) async {
    if (!habit.reminderEnabled) return;

    final androidDetails = const AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    final parts = habit.reminderTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = parts.length > 1 ? int.parse(parts[1]) : 0;

    final now = DateTime.now();
    var scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      habit.id.hashCode,
      '⏰ ${habit.iconEmoji} ${habit.name}',
      "Don't forget to complete your habit today!",
      tz.TZDateTime.from(scheduledDate, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelHabitReminder(String habitId) async {
    await _notifications.cancel(habitId.hashCode);
  }

  Future<void> cancelAllReminders() async {
    await _notifications.cancelAll();
  }

  Future<void> scheduleEveningNudge() async {
    final now = DateTime.now();
    var scheduledTime = DateTime(now.year, now.month, now.day, 21, 0);
    
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'habit_reminders',
      'Habit Reminders',
      channelDescription: 'Notifications for habit reminders',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.zonedSchedule(
      1001,
      "Don't break your streak! 🔥",
      'Keep going! Complete your remaining habits.',
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> scheduleMoodReminder() async {
    final now = DateTime.now();
    var scheduledTime = DateTime(now.year, now.month, now.day, 21, 0);
    
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'mood',
      'Mood',
      channelDescription: 'Notifications for mood tracking',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.zonedSchedule(
      1003,
      'How was your day? 🌙',
      'Take a moment to log your mood',
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> scheduleWeeklySummary() async {
    final now = DateTime.now();
    var scheduledTime = DateTime(now.year, now.month, now.day, 20, 0);
    
    while (scheduledTime.weekday != DateTime.sunday || scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'achievements',
      'Achievements',
      channelDescription: 'Notifications for achievements',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.zonedSchedule(
      4000,
      '📊 Your week at a glance',
      'Tap to see your weekly report',
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> requestPermissions() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }
}
