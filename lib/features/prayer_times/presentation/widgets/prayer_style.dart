import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart';

/// What to tell the reader when their location couldn't be read.
String locationProblemText(LocationProblem problem) => switch (problem) {
  LocationProblem.serviceOff => 'Location is off on this phone. Tap to turn it on.',
  LocationProblem.denied => 'Location was not allowed. Tap to try again.',
  LocationProblem.deniedForever => 'Location is blocked for this app. Tap to allow it in Settings.',
  LocationProblem.unavailable => "Couldn't find where you are. Tap to try again.",
};

extension PrayerMethodStyle on PrayerMethod {
  String get label => switch (this) {
    PrayerMethod.muslimWorldLeague => 'Muslim World League',
    PrayerMethod.karachi => 'University of Islamic Sciences, Karachi',
    PrayerMethod.ummAlQura => 'Umm al-Qura, Makkah',
    PrayerMethod.egyptian => 'Egyptian General Authority',
    PrayerMethod.northAmerica => 'ISNA, North America',
    PrayerMethod.dubai => 'Dubai',
    PrayerMethod.kuwait => 'Kuwait',
    PrayerMethod.qatar => 'Qatar',
    PrayerMethod.singapore => 'MUIS, Singapore',
    PrayerMethod.turkey => 'Diyanet, Turkey',
    PrayerMethod.moonsightingCommittee => 'Moonsighting Committee',
  };
}
