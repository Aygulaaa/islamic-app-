import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';

/// Which way the Kaaba lies from a place, and how far.
class QiblaDirection {
  /// Degrees clockwise from true north.
  final double bearing;
  final double distanceKm;

  const QiblaDirection({required this.bearing, required this.distanceKm});
}

/// Where the top of the phone points.
class CompassReading {
  /// Degrees clockwise from true north.
  final double heading;

  /// Possible error either way, in degrees; null when the phone can't say.
  final double? accuracy;

  const CompassReading({required this.heading, this.accuracy});
}

abstract class QiblaRepository {
  QiblaDirection qibla(PrayerLocation location);

  /// The phone's heading, corrected to true north for [location]. Empty or
  /// silent on a phone without a compass.
  Stream<CompassReading> compass(PrayerLocation location);
}
