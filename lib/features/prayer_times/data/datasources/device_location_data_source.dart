import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart';

/// Where the phone is. Approximate location is enough: prayer times shift
/// by about a minute every 15 km.
@lazySingleton
class DeviceLocationDataSource {
  Future<PrayerLocation> current({required bool ask}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.serviceOff);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ask) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.deniedForever);
    }
    if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
      throw const LocationException(LocationProblem.denied);
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      // No fix in time (indoors, flight mode): the last one is close enough.
      position = await Geolocator.getLastKnownPosition();
    }
    if (position == null) throw const LocationException(LocationProblem.unavailable);

    return PrayerLocation(_round(position.latitude), _round(position.longitude));
  }

  Future<void> openSettings({required bool forApp}) =>
      forApp ? Geolocator.openAppSettings() : Geolocator.openLocationSettings();

  /// Two decimals, about a kilometre.
  static double _round(double value) => (value * 100).roundToDouble() / 100;
}
