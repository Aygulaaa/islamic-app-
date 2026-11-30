import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_clock.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Sends a notification on the phone when each prayer's time begins, with
/// the time it must be prayed by.
@lazySingleton
class PrayerNotificationScheduler {
  /// Prayer notifications use ids from here up, clear of any others.
  static const _firstId = 7000;
  static const _maxCount = 100;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer_times',
      'Prayer times',
      channelDescription: 'A notification when each prayer begins',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() => _ready ??= _setUp();

  Future<void> _setUp() async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // Notifications are scheduled for an instant, so they still arrive on
      // time in UTC.
      debugPrint('Local time zone unknown, using UTC: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Asked for when the reader turns reminders on, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// Asks to send notifications, and on Android for exact timing so they
  /// don't arrive minutes late; true when notifications are allowed.
  Future<bool> requestPermission() async {
    await _init();
    if (_android case final android?) {
      final allowed = await android.requestNotificationsPermission() ?? false;
      if (allowed && !(await android.canScheduleExactNotifications() ?? false)) {
        await android.requestExactAlarmsPermission();
      }
      return allowed;
    }
    if (_ios case final ios?) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  /// Opens the system page where the reader can allow notifications again.
  Future<void> openSettings() async {
    await _init();
    await _plugin.openAppNotificationSettings();
  }

  /// Replaces the scheduled prayer notifications with one at the start of
  /// each of [windows] still ahead.
  Future<void> schedule(List<PrayerWindow> windows) async {
    await _init();
    await cancel();

    final now = DateTime.now();
    final h24 = PlatformDispatcher.instance.alwaysUse24HourFormat;
    // Exact alarms need the reader's leave on Android 14+; without it the
    // system may deliver a little late.
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    final ahead = windows.where((w) => w.start.isAfter(now)).take(_maxCount);

    for (final (i, window) in ahead.indexed) {
      await _plugin.zonedSchedule(
        id: _firstId + i,
        scheduledDate: tz.TZDateTime.from(window.start, tz.local),
        notificationDetails: _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        title: '${window.prayer.label} · ${window.prayer.arabic}',
        body: window.prayer == QadaPrayer.isha
            ? 'It is time for Isha. Pray before Fajr at '
                  '${formatClock(window.end, h24: h24)}.'
            : 'It is time for ${window.prayer.label}. Pray before '
                  '${formatClock(window.end, h24: h24)}.',
      );
    }
  }

  Future<void> cancel() async {
    await _init();
    for (final request in await _plugin.pendingNotificationRequests()) {
      if (request.id >= _firstId && request.id < _firstId + _maxCount) {
        await _plugin.cancel(id: request.id);
      }
    }
  }
}
