import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';

/// Why the phone's location could not be read.
enum LocationProblem { serviceOff, denied, deniedForever, unavailable }

class LocationException implements Exception {
  final LocationProblem problem;

  const LocationException(this.problem);

  @override
  String toString() => 'LocationException($problem)';
}

/// Prayer times worked out on the phone from where it is, and the
/// notifications sent when each prayer begins.
abstract class PrayerTimesRepository {
  PrayerSettings settings();

  Future<void> saveSettings(PrayerSettings settings);

  /// The last place times were worked out for, if any.
  PrayerLocation? savedLocation();

  /// Reads where the phone is now and keeps it. With [ask], asks for
  /// permission when it hasn't been given; otherwise only uses permission
  /// already granted. Throws a [LocationException].
  Future<PrayerLocation> locate({required bool ask});

  /// Opens the system page where location can be allowed for the app
  /// ([forApp]) or switched on for the phone.
  Future<void> openLocationSettings({required bool forApp});

  PrayerDay day(PrayerLocation location, DateTime date, PrayerSettings settings);

  /// Asks to send notifications; true when allowed.
  Future<bool> allowReminders();

  /// Opens the system page where notifications can be allowed again.
  Future<void> openReminderSettings();

  /// Replaces every scheduled prayer notification with the ones [settings]
  /// asks for, over the coming days.
  Future<void> scheduleReminders(PrayerLocation location, PrayerSettings settings);
}
