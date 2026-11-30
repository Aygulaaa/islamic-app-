import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geomag/geomag.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/qibla_repository.dart';

@LazySingleton(as: QiblaRepository)
class QiblaRepositoryImpl implements QiblaRepository {
  static const _earthRadiusKm = 6371.0;

  @override
  QiblaDirection qibla(PrayerLocation location) => QiblaDirection(
    bearing: Qibla(Coordinates(location.latitude, location.longitude)).direction,
    distanceKm: _distanceKm(location, Qibla.MAKKAH),
  );

  @override
  Stream<CompassReading> compass(PrayerLocation location) {
    // iOS reports true north already; Android reports magnetic north, which
    // is off by the local declination (over 10° in places).
    final declination = defaultTargetPlatform == TargetPlatform.android
        ? GeoMag().calculate(location.latitude, location.longitude).dec
        : 0.0;

    return (FlutterCompass.events ?? const Stream<CompassEvent>.empty())
        // A negative heading means the phone has no fix yet.
        .where((event) => event.heading != null && event.heading! >= 0)
        .map((event) => CompassReading(
              heading: (event.heading! + declination) % 360,
              accuracy: event.accuracy,
            ));
  }

  /// Great-circle distance (haversine).
  static double _distanceKm(PrayerLocation from, Coordinates to) {
    double rad(double degrees) => degrees * math.pi / 180;
    final dLat = rad(to.latitude - from.latitude);
    final dLon = rad(to.longitude - from.longitude);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(from.latitude)) * math.cos(rad(to.latitude)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * _earthRadiusKm * math.asin(math.sqrt(a));
  }
}
