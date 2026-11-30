import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Prayer settings and the last known place, kept on the phone so times
/// show straight away, even offline.
@lazySingleton
class PrayerTimesLocalDataSource {
  static const _settingsKey = 'prayer_settings';
  static const _locationKey = 'prayer_location';

  final SharedPreferences _prefs;

  PrayerTimesLocalDataSource(this._prefs);

  PrayerSettings settings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const PrayerSettings();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      const defaults = PrayerSettings();
      return PrayerSettings(
        method: PrayerMethod.values.asNameMap()[json['method']] ?? defaults.method,
        hanafiAsr: json['hanafiAsr'] as bool? ?? defaults.hanafiAsr,
        reminders: json['reminders'] as bool? ?? defaults.reminders,
        muted: {
          for (final name in json['muted'] as List? ?? const [])
            ?QadaPrayer.values.asNameMap()[name],
        },
      );
    } catch (_) {
      return const PrayerSettings(); // Unreadable: start fresh rather than crash.
    }
  }

  Future<void> saveSettings(PrayerSettings settings) => _prefs.setString(
    _settingsKey,
    jsonEncode({
      'method': settings.method.name,
      'hanafiAsr': settings.hanafiAsr,
      'reminders': settings.reminders,
      'muted': [for (final prayer in settings.muted) prayer.name],
    }),
  );

  PrayerLocation? location() {
    final value = _prefs.getStringList(_locationKey);
    final latitude = double.tryParse(value?.first ?? '');
    final longitude = double.tryParse(value?.last ?? '');
    if (value?.length != 2 || latitude == null || longitude == null) return null;
    return PrayerLocation(latitude, longitude);
  }

  Future<void> saveLocation(PrayerLocation location) =>
      _prefs.setStringList(_locationKey, ['${location.latitude}', '${location.longitude}']);
}
