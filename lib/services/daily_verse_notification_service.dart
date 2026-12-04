import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'bible_service.dart';
import 'daily_encouragement_service.dart';
import 'je_wajua_discovery_service.dart';

class DailyVerseNotificationTarget {
  const DailyVerseNotificationTarget({
    required this.bookName,
    required this.chapterNumber,
    required this.chapterCount,
    required this.verseNumber,
  });

  final String bookName;
  final int chapterNumber;
  final int chapterCount;
  final int verseNumber;
}

class DailyVerseNotificationService {
  DailyVerseNotificationService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static bool _permissionRequestInProgress = false;

  static void Function(DailyVerseNotificationTarget target)? onNotificationTap;
  static DailyVerseNotificationTarget? _pendingTarget;
  static void Function(JeWajuaDiscovery discovery)? onJeWajuaRead;
  static JeWajuaDiscovery? _pendingJeWajua;

  static const String _channelId = 'neno_la_leo_channel';
  static const String _channelName = 'Neno la Leo';
  static const String _channelDescription = 'Arifa ya kila siku ya Neno la Leo';

  // Shared presentation for scheduled morning and evening notifications.
  static String _notificationTitleForHour(int hour) =>
      hour == 7 ? 'Neno la Leo ☀️' : 'Neno la Leo 🌘';
  static const Color _notificationAccent = Color(0xFFD4A017);

  static String _buildNotificationBody(DailyBibleVerse verse, String greeting) {
    return '${verse.verseText}\n\n'
        '📖 ${verse.reference}\n\n'
        '❤️ $greeting\n\n';
  }

  static NotificationDetails _notificationDetails(String body) {
    return NotificationDetails(
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        color: _notificationAccent,
        styleInformation: BigTextStyleInformation(body),
      ),
    );
  }

  /// Initialize local notifications.
  static Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Dar_es_Salaam'));

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings =
        InitializationSettings(
          android: androidSettings,
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
            notificationCategories: [
              DarwinNotificationCategory(
                'je_wajua_category',
                actions: [
                  DarwinNotificationAction.plain(
                    'je_wajua_read',
                    'Soma Andiko',
                    options: {DarwinNotificationActionOption.foreground},
                  ),
                ],
              ),
            ],
          ),
        );

    await _notifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    final NotificationAppLaunchDetails? launchDetails = await _notifications
        .getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _storeOrOpenPayload(launchDetails?.notificationResponse?.payload);
    }

    await _requestNotificationPermission();

    _initialized = true;
  }

  /// Ask for notification permission on supported Android versions.
  static Future<void> _requestNotificationPermission() async {
    if (_permissionRequestInProgress) {
      return;
    }

    _permissionRequestInProgress = true;

    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      await androidPlugin?.requestNotificationsPermission();
      final iosPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iosPlugin?.requestPermissions(
        alert: true,
        badge: false,
        sound: true,
      );
    } on PlatformException catch (error) {
      if (error.code != 'permissionRequestInProgress') {
        rethrow;
      }
    } finally {
      _permissionRequestInProgress = false;
    }
  }

  /// Called when the user taps the Neno la Leo notification.
  static void _onNotificationTapped(NotificationResponse notificationResponse) {
    _storeOrOpenPayload(notificationResponse.payload);
  }

  static void _storeOrOpenPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      return;
    }

    if (payload.startsWith('JW|')) {
      final String discoveryId = payload.substring(3);
      for (final JeWajuaDiscovery discovery
          in JeWajuaDiscoveryService.discoveries) {
        if (discovery.id == discoveryId) {
          final handler = onJeWajuaRead;
          if (handler == null) {
            _pendingJeWajua = discovery;
          } else {
            handler(discovery);
          }
          return;
        }
      }
      return;
    }

    final List<String> parts = payload.split('|');

    // Current payload format:
    // bookName|chapterNumber|chapterCount|verseNumber
    if (parts.length != 4) {
      return;
    }

    final int? chapterNumber = int.tryParse(parts[1]);
    final int? chapterCount = int.tryParse(parts[2]);
    final int? verseNumber = int.tryParse(parts[3]);

    if (chapterNumber == null || chapterCount == null || verseNumber == null) {
      return;
    }

    final DailyVerseNotificationTarget target = DailyVerseNotificationTarget(
      bookName: parts[0],
      chapterNumber: chapterNumber,
      chapterCount: chapterCount,
      verseNumber: verseNumber,
    );

    final handler = onNotificationTap;

    if (handler != null) {
      handler(target);
    } else {
      _pendingTarget = target;
    }
  }

  /// Opens a notification that launched the app once normal app navigation
  /// is ready (after the splash screen has opened HomeScreen).
  static void openPendingNotification() {
    final JeWajuaDiscovery? pendingDiscovery = _pendingJeWajua;
    final jeWajuaHandler = onJeWajuaRead;
    if (pendingDiscovery != null && jeWajuaHandler != null) {
      _pendingJeWajua = null;
      jeWajuaHandler(pendingDiscovery);
    }

    final DailyVerseNotificationTarget? target = _pendingTarget;
    final handler = onNotificationTap;

    if (target == null || handler == null) {
      return;
    }

    _pendingTarget = null;
    handler(target);
  }

  // Keep Je, Wajua? notification IDs separate from Neno la Leo IDs.
  static int _jeWajuaNotificationIdForDate(DateTime date) {
    return 70000000 +
        ((date.year % 100) * 10000) +
        (date.month * 100) +
        date.day;
  }

  static NotificationDetails _jeWajuaNotificationDetails(String body) {
    return NotificationDetails(
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        categoryIdentifier: 'je_wajua_category',
      ),
      android: AndroidNotificationDetails(
        'je_wajua_channel',
        'Je, Wajua?',
        channelDescription: 'Ugunduzi wa Biblia wa kila siku',
        importance: Importance.high,
        priority: Priority.high,
        color: const Color(0xFFD4A017),
        styleInformation: BigTextStyleInformation(body),
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            'je_wajua_read',
            'Soma Andiko',
            showsUserInterface: true,
          ),
        ],
      ),
    );
  }

  static String _jeWajuaNotificationBody(JeWajuaDiscovery discovery) {
    final String references = discovery.references
        .map((JeWajuaReference reference) => reference.display)
        .join(' · ');
    return '${discovery.headline}\n\n'
        '${discovery.fact}\n\n'
        '✨ ${discovery.moreDetail}\n\n'
        '📖 $references';
  }

  /// Schedule one Je, Wajua? discovery per day at 12:00 noon.
  /// Rebuilds its own schedule without cancelling Neno la Leo notifications.
  static Future<void> scheduleJeWajuaNotifications({
    int daysToSchedule = 30,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final DateTime now = DateTime.now();
    for (int i = -1; i <= 60; i++) {
      final DateTime date = DateTime(now.year, now.month, now.day + i);
      await _notifications.cancel(_jeWajuaNotificationIdForDate(date));
    }

    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    bool exactAllowed = false;
    try {
      exactAllowed =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
    } on PlatformException {
      // Inexact scheduling remains available when special alarm access is not.
    }
    AndroidScheduleMode scheduleMode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    for (int i = 0; i < daysToSchedule; i++) {
      final DateTime date = DateTime(now.year, now.month, now.day + i);
      final DateTime noon = DateTime(date.year, date.month, date.day, 12);
      if (!noon.isAfter(now)) {
        continue;
      }

      final JeWajuaDiscovery discovery =
          JeWajuaDiscoveryService.discoveryForDate(date);
      final String body = _jeWajuaNotificationBody(discovery);
      final int id = _jeWajuaNotificationIdForDate(date);
      final tz.TZDateTime scheduledTime = tz.TZDateTime.from(noon, tz.local);
      final NotificationDetails details = _jeWajuaNotificationDetails(body);
      final String payload = 'JW|${discovery.id}';

      try {
        await _notifications.zonedSchedule(
          id,
          '💡 Je, Wajua?',
          body,
          scheduledTime,
          details,
          androidScheduleMode: scheduleMode,
          payload: payload,
        );
      } on PlatformException catch (error) {
        if (scheduleMode != AndroidScheduleMode.exactAllowWhileIdle ||
            error.code != 'exact_alarms_not_permitted') {
          rethrow;
        }
        scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
        await _notifications.zonedSchedule(
          id,
          '💡 Je, Wajua?',
          body,
          scheduledTime,
          details,
          androidScheduleMode: scheduleMode,
          payload: payload,
        );
      }
    }
  }

  /// Schedule Neno la Leo notifications for upcoming days.
  ///
  /// The same Neno la Leo and encouraging greeting are scheduled twice each
  /// day: at 07:00 and 19:00. Greetings are separate from Scripture text.
  static Future<void> scheduleDailyVerseNotifications({
    int daysToSchedule = 30,
  }) async {
    // Remove previously scheduled Neno la Leo notifications before
    // rebuilding the schedule.
    await cancelScheduledDailyVerseNotifications();

    // Use accurate alarms when Android has authorized them. Otherwise keep
    // scheduling notifications without requiring special alarm access.
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    bool exactAlarmsAllowed = false;
    try {
      exactAlarmsAllowed =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
    } on PlatformException catch (error) {
      debugPrint('[NENO LA LEO] Exact-alarm check failed: ${error.code}');
    }

    AndroidScheduleMode scheduleMode = exactAlarmsAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    debugPrint('[NENO LA LEO] Scheduling mode: $scheduleMode');

    final DateTime now = DateTime.now();
    const List<int> notificationHours = <int>[7, 19];

    for (int i = 0; i < daysToSchedule; i++) {
      final DateTime date = DateTime(now.year, now.month, now.day + i);

      final DailyBibleVerse verse = await BibleService.getVerseOfTheDay(
        date: date,
      );
      final String greeting = DailyEncouragementService.messageForDate(date);

      for (final int hour in notificationHours) {
        final DateTime scheduledDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          hour,
          0,
        );

        // Do not schedule a notification for a time that has already passed.
        if (scheduledDateTime.isBefore(now)) {
          continue;
        }

        final tz.TZDateTime scheduledTime = tz.TZDateTime.from(
          scheduledDateTime,
          tz.local,
        );

        final String notificationBody = _buildNotificationBody(verse, greeting);

        final int notificationId = _notificationIdForDateAndHour(date, hour);
        final String payload =
            '${verse.bookName}|${verse.chapterNumber}|${verse.chapterCount}|${verse.verseNumber}';

        try {
          await _notifications.zonedSchedule(
            notificationId,
            _notificationTitleForHour(hour),
            notificationBody,
            scheduledTime,
            _notificationDetails(notificationBody),
            androidScheduleMode: scheduleMode,
            payload: payload,
          );
        } on PlatformException catch (error) {
          // Permission might have been revoked after the initial check.
          // Retry this and subsequent notifications in inexact mode.
          if (scheduleMode != AndroidScheduleMode.exactAllowWhileIdle ||
              error.code != 'exact_alarms_not_permitted') {
            rethrow;
          }
          scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
          debugPrint(
            '[NENO LA LEO] Exact alarms denied; using inexact fallback.',
          );
          await _notifications.zonedSchedule(
            notificationId,
            _notificationTitleForHour(hour),
            notificationBody,
            scheduledTime,
            _notificationDetails(notificationBody),
            androidScheduleMode: scheduleMode,
            payload: payload,
          );
        }
      }
    }
  }

  /// Cancel only the notification IDs reserved for Neno la Leo.
  static Future<void> cancelScheduledDailyVerseNotifications() async {
    final DateTime today = DateTime.now();

    // Clear the old once-daily IDs and the new twice-daily IDs.
    for (int i = -1; i <= 60; i++) {
      final DateTime date = DateTime(today.year, today.month, today.day + i);

      await _notifications.cancel(_legacyNotificationIdForDate(date));
      await _notifications.cancel(_notificationIdForDateAndHour(date, 7));
      await _notifications.cancel(_notificationIdForDateAndHour(date, 19));
    }
  }

  static int _legacyNotificationIdForDate(DateTime date) {
    return ((date.year % 100) * 10000) + (date.month * 100) + date.day;
  }

  static int _notificationIdForDateAndHour(DateTime date, int hour) {
    // Examples:
    // 2026-09-22 at 07:00 -> 26092207
    // 2026-09-22 at 19:00 -> 26092219
    return (_legacyNotificationIdForDate(date) * 100) + hour;
  }
}
