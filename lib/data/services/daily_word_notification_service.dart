import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/faith_calendar_event.dart';
import '../repositories/bible_repository.dart';

class DailyWordNotificationService {
  DailyWordNotificationService._();

  static final instance = DailyWordNotificationService._();
  static const _notificationIdBase = 7400;
  static const _daysToSchedule = 30;
  static const _readingReminderIdBase = 7500;
  static const _readingReminderHours = <int>[0, 3, 6, 9, 12, 15, 18, 21];

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void> _operations = Future<void>.value();

  Future<void> _serialize(Future<void> Function() operation) {
    final result = _operations.then((_) => operation());
    _operations = result.catchError((Object _) {});
    return result;
  }

  Future<void> initialize() async {
    if (kIsWeb) return;
    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));
    if (_initialized) return;

    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    if (initialized != true) {
      throw StateError('Daily Word notifications could not initialize.');
    }
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final requested = await android.requestNotificationsPermission();
      return await android.areNotificationsEnabled() ?? requested ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final requested = await ios.requestPermissions(
        alert: true,
        badge: false,
        sound: true,
      );
      final status = await ios.checkPermissions();
      return status?.isEnabled ?? requested ?? false;
    }
    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macos != null) {
      final requested = await macos.requestPermissions(
        alert: true,
        badge: false,
        sound: true,
      );
      final status = await macos.checkPermissions();
      return status?.isEnabled ?? requested ?? false;
    }
    return false;
  }

  Future<bool> areNotificationsEnabled() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macos != null) {
      return (await macos.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  Future<void> openNotificationSettings() async {
    if (kIsWeb) return;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      await android.openAppNotificationSettings();
      return;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      await ios.openAppNotificationSettings();
      return;
    }
    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    await macos?.openAppNotificationSettings();
  }

  Future<bool> canScheduleExactAlarms() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    return await android.canScheduleExactNotifications() ?? false;
  }

  Future<bool> requestExactAlarmPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    if (await android.canScheduleExactNotifications() ?? false) return true;
    await android.requestExactAlarmsPermission();
    return await android.canScheduleExactNotifications() ?? false;
  }

  Future<void> scheduleDailyWords({
    required BibleRepository repository,
    required int versionId,
    DateTime? now,
  }) => _serialize(() async {
    if (kIsWeb) return;
    await initialize();
    final permissionGranted = await areNotificationsEnabled();
    if (!permissionGranted) {
      throw StateError('Notification permission has not been granted.');
    }
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final notifications = <({int id, DateTime date, String body})>[];

    for (var dayOffset = 0; dayOffset < _daysToSchedule; dayOffset++) {
      final date = today.add(Duration(days: dayOffset));
      final scheduledDate = timezone.TZDateTime(
        timezone.local,
        date.year,
        date.month,
        date.day,
        8,
      );
      if (!scheduledDate.isAfter(current)) continue;
      final verse = await repository.dailyWordVerse(date, versionId: versionId);
      final body =
          '${verse.text} - ${verse.reference} (${verse.versionAbbreviation})';
      notifications.add((
        id: _notificationIdBase + dayOffset,
        date: date,
        body: body,
      ));
    }

    for (var index = 0; index < _daysToSchedule; index++) {
      await _plugin.cancel(id: _notificationIdBase + index);
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_word',
        'Today’s Word',
        channelDescription: 'Daily Scripture reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    for (final notification in notifications) {
      final scheduledDate = timezone.TZDateTime(
        timezone.local,
        notification.date.year,
        notification.date.month,
        notification.date.day,
        8,
      );
      await _plugin.zonedSchedule(
        id: notification.id,
        title: 'Today’s Word',
        body: notification.body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    final pendingIds = (await _plugin.pendingNotificationRequests())
        .map((request) => request.id)
        .toSet();
    final missingIds = notifications
        .map((notification) => notification.id)
        .where((id) => !pendingIds.contains(id))
        .toList();
    if (missingIds.isNotEmpty) {
      throw StateError(
        'Some Daily Word reminders were not scheduled: ${missingIds.join(', ')}',
      );
    }
  });

  Future<void> cancelDailyWords() => _serialize(() async {
    if (kIsWeb) return;
    await initialize();
    for (var index = 0; index < _daysToSchedule; index++) {
      await _plugin.cancel(id: _notificationIdBase + index);
    }
  });

  /// Schedules one repeating local reminder for each requested time of day.
  /// Android reminders are inexact so they work without exact-alarm access.
  Future<void> scheduleBibleReadingReminders() => _serialize(() async {
    if (kIsWeb) return;
    await initialize();
    if (!await areNotificationsEnabled()) {
      throw StateError('Notification permission has not been granted.');
    }

    final now = timezone.TZDateTime.now(timezone.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'bible_reading_reminders',
        'Bible reading reminders',
        channelDescription: 'Gentle reminders to spend time reading the Bible',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    for (var index = 0; index < _readingReminderHours.length; index++) {
      final hour = _readingReminderHours[index];
      var scheduled = timezone.TZDateTime(
        timezone.local,
        now.year,
        now.month,
        now.day,
        hour,
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: _readingReminderIdBase + index,
        title: 'Time for the Bible',
        body: 'Take a quiet moment to read God\'s Word.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    final pendingIds = (await _plugin.pendingNotificationRequests())
        .map((request) => request.id)
        .toSet();
    final missing = List<int>.generate(
      _readingReminderHours.length,
      (index) => _readingReminderIdBase + index,
    ).where((id) => !pendingIds.contains(id));
    if (missing.isNotEmpty) {
      throw StateError('Some Bible reading reminders could not be scheduled.');
    }
  });

  Future<void> cancelBibleReadingReminders() => _serialize(() async {
    if (kIsWeb) return;
    await initialize();
    for (var index = 0; index < _readingReminderHours.length; index++) {
      await _plugin.cancel(id: _readingReminderIdBase + index);
    }
  });

  Future<void> scheduleFaithCalendarEvents(
    List<FaithCalendarEvent> events, {
    DateTime? now,
  }) => _serialize(() async {
    if (kIsWeb) return;
    await initialize();
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload?.startsWith(_faithCalendarPayloadPrefix) ?? false) {
        await _plugin.cancel(id: request.id);
      }
    }
    if (events.isEmpty) return;
    if (!await areNotificationsEnabled()) {
      throw StateError('Notification permission has not been granted.');
    }

    final exact = await canScheduleExactAlarms();
    final current = timezone.TZDateTime.from(
      now ?? DateTime.now(),
      timezone.local,
    );
    final today = DateTime(current.year, current.month, current.day);
    final notifications =
        <({int id, FaithCalendarEvent event, timezone.TZDateTime date})>[];

    for (final event in events) {
      final start = event.startsAt;
      final startDay = DateTime(start.year, start.month, start.day);
      final baseDay =
          event.repeat == FaithCalendarRepeat.once || startDay.isAfter(today)
          ? startDay
          : today;
      final horizon = event.repeat == FaithCalendarRepeat.once ? 1 : 35;
      for (var dayOffset = 0; dayOffset < horizon; dayOffset++) {
        final day = baseDay.add(Duration(days: dayOffset));
        if (event.repeat == FaithCalendarRepeat.weekly &&
            day.weekday != startDay.weekday) {
          continue;
        }
        final scheduled = timezone.TZDateTime(
          timezone.local,
          day.year,
          day.month,
          day.day,
          start.hour,
          start.minute,
        );
        if (!scheduled.isAfter(current)) continue;
        notifications.add((
          id: _faithCalendarNotificationId(event.id, scheduled),
          event: event,
          date: scheduled,
        ));
        if (event.repeat == FaithCalendarRepeat.once) break;
      }
    }

    const androidDetails = AndroidNotificationDetails(
      'faith_calendar',
      'Faith Calendar',
      channelDescription: 'Reminders for your faith calendar events',
      importance: Importance.high,
      priority: Priority.high,
    );
    for (final notification in notifications) {
      await _plugin.zonedSchedule(
        id: notification.id,
        title: notification.event.title,
        body: _faithCalendarBody(notification.event),
        scheduledDate: notification.date,
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$_faithCalendarPayloadPrefix${notification.event.id}',
      );
    }

    final pendingIds = (await _plugin.pendingNotificationRequests())
        .map((request) => request.id)
        .toSet();
    final missing = notifications.where(
      (item) => !pendingIds.contains(item.id),
    );
    if (missing.isNotEmpty) {
      throw StateError(
        'Some Faith Calendar reminders could not be scheduled (${missing.length}).',
      );
    }
  });

  static const _faithCalendarPayloadPrefix = 'veralume_faith_calendar:';

  int _faithCalendarNotificationId(String eventId, timezone.TZDateTime date) {
    var hash = 0x811c9dc5;
    final value = '$eventId:${date.millisecondsSinceEpoch}';
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return 1000000 + ((hash & 0x7fffffff) % 1000000000);
  }

  String _faithCalendarBody(FaithCalendarEvent event) {
    final label = switch (event.category) {
      FaithCalendarCategory.devotional => 'devotional',
      FaithCalendarCategory.prayer => 'prayer',
      FaithCalendarCategory.bibleStudy => 'Bible study',
      FaithCalendarCategory.church => 'church',
      FaithCalendarCategory.personal => 'faith event',
    };
    final notes = event.notes.trim();
    return notes.isEmpty ? 'It is time for your $label.' : notes;
  }
}
