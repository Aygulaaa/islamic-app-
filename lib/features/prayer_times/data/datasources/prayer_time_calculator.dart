import 'package:adhan/adhan.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// Works prayer times out from the sun's position, on the phone and offline.
@lazySingleton
class PrayerTimeCalculator {
  PrayerDay day(PrayerLocation location, DateTime date, PrayerSettings settings) {
    final coordinates = Coordinates(location.latitude, location.longitude);
    final parameters = _method(settings.method).getParameters()
      ..madhab = settings.hanafiAsr ? Madhab.hanafi : Madhab.shafi;

    // Built from the calendar date, not +24 h, so a clock change can't skip
    // or repeat a day.
    final today = PrayerTimes(
      coordinates,
      DateComponents(date.year, date.month, date.day),
      parameters,
    );
    final tomorrow = PrayerTimes(
      coordinates,
      DateComponents.from(DateTime(date.year, date.month, date.day + 1)),
      parameters,
    );

    return PrayerDay(
      date: DateTime(date.year, date.month, date.day),
      sunrise: today.sunrise,
      windows: [
        PrayerWindow(prayer: QadaPrayer.fajr, start: today.fajr, end: today.sunrise),
        PrayerWindow(prayer: QadaPrayer.dhuhr, start: today.dhuhr, end: today.asr),
        PrayerWindow(prayer: QadaPrayer.asr, start: today.asr, end: today.maghrib),
        PrayerWindow(prayer: QadaPrayer.maghrib, start: today.maghrib, end: today.isha),
        PrayerWindow(prayer: QadaPrayer.isha, start: today.isha, end: tomorrow.fajr),
      ],
    );
  }

  static CalculationMethod _method(PrayerMethod method) => switch (method) {
    PrayerMethod.muslimWorldLeague => CalculationMethod.muslim_world_league,
    PrayerMethod.karachi => CalculationMethod.karachi,
    PrayerMethod.ummAlQura => CalculationMethod.umm_al_qura,
    PrayerMethod.egyptian => CalculationMethod.egyptian,
    PrayerMethod.northAmerica => CalculationMethod.north_america,
    PrayerMethod.dubai => CalculationMethod.dubai,
    PrayerMethod.kuwait => CalculationMethod.kuwait,
    PrayerMethod.qatar => CalculationMethod.qatar,
    PrayerMethod.singapore => CalculationMethod.singapore,
    PrayerMethod.turkey => CalculationMethod.turkey,
    PrayerMethod.moonsightingCommittee => CalculationMethod.moon_sighting_committee,
  };
}
