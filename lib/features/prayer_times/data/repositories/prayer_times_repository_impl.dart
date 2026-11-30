import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/device_location_data_source.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_notification_scheduler.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_time_calculator.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_times_local_data_source.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart';

@LazySingleton(as: PrayerTimesRepository)
class PrayerTimesRepositoryImpl implements PrayerTimesRepository {
  /// iOS keeps at most 64 pending notifications per app: 12 days of five
  /// prayers fit. They are topped up every time the app opens.
  static const _reminderDays = 12;

  final PrayerTimesLocalDataSource _local;
  final DeviceLocationDataSource _device;
  final PrayerTimeCalculator _calculator;
  final PrayerNotificationScheduler _notifications;

  PrayerTimesRepositoryImpl(this._local, this._device, this._calculator, this._notifications);

  @override
  PrayerSettings settings() => _local.settings();

  @override
  Future<void> saveSettings(PrayerSettings settings) => _local.saveSettings(settings);

  @override
  PrayerLocation? savedLocation() => _local.location();

  @override
  Future<PrayerLocation> locate({required bool ask}) async {
    final location = await _device.current(ask: ask);
    await _local.saveLocation(location);
    return location;
  }

  @override
  Future<void> openLocationSettings({required bool forApp}) => _device.openSettings(forApp: forApp);

  @override
  PrayerDay day(PrayerLocation location, DateTime date, PrayerSettings settings) =>
      _calculator.day(location, date, settings);

  @override
  Future<bool> allowReminders() => _notifications.requestPermission();

  @override
  Future<void> openReminderSettings() => _notifications.openSettings();

  @override
  Future<void> scheduleReminders(PrayerLocation location, PrayerSettings settings) {
    if (!settings.reminders) return _notifications.cancel();

    final today = DateTime.now();
    return _notifications.schedule([
      for (var i = 0; i < _reminderDays; i++)
        for (final window in day(location, DateTime(today.year, today.month, today.day + i), settings).windows)
          if (settings.remindsOf(window.prayer)) window,
    ]);
  }
}
