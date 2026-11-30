import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/prayer_times/data/repositories/qibla_repository_impl.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/qibla_repository.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/qibla_cubit.dart';

const _istanbul = PrayerLocation(41.01, 28.98);

class _FakeQibla implements QiblaRepository {
  final readings = StreamController<CompassReading>(sync: true);
  final double bearing;

  _FakeQibla({this.bearing = 150});

  @override
  QiblaDirection qibla(PrayerLocation location) => QiblaDirection(bearing: bearing, distanceKm: 2400);

  @override
  Stream<CompassReading> compass(PrayerLocation location) => readings.stream;
}

void main() {
  group('the way to the Kaaba', () {
    final repository = QiblaRepositoryImpl();

    test('from Istanbul, south-east, about 2,400 km', () {
      final qibla = repository.qibla(_istanbul);
      expect(qibla.bearing, closeTo(151.6, 0.5));
      expect(qibla.distanceKm, closeTo(2400, 50));
    });

    test('from New York, north-east', () {
      expect(repository.qibla(const PrayerLocation(40.71, -74.01)).bearing, closeTo(58.5, 0.5));
    });
  });

  group('QiblaCubit', () {
    test('says which way to turn, and when the phone faces the Qibla', () {
      final repository = _FakeQibla();
      final cubit = QiblaCubit(repository)..start(_istanbul);

      repository.readings.add(const CompassReading(heading: 100));
      expect(cubit.state.status, CompassStatus.live);
      expect(cubit.state.turn, 50, reason: 'Kaaba at 150°, phone at 100°: turn right');
      expect(cubit.state.facing, isFalse);

      // Settles towards new readings rather than jumping to them.
      for (var i = 0; i < 40; i++) {
        repository.readings.add(const CompassReading(heading: 152));
      }
      expect(cubit.state.turn!, closeTo(-2, 0.1));
      expect(cubit.state.facing, isTrue);
      cubit.close();
    });

    test('crossing north is a small step, not a spin', () {
      final repository = _FakeQibla(bearing: 5);
      final cubit = QiblaCubit(repository)..start(_istanbul);

      repository.readings.add(const CompassReading(heading: 355));
      expect(cubit.state.turn, closeTo(10, 1e-9), reason: 'right across north, not 350° left');

      repository.readings.add(const CompassReading(heading: 5));
      expect(cubit.state.heading, closeTo(357.5, 1e-9), reason: 'a quarter of the 10° step');
      cubit.close();
    });

    test('a low accuracy asks for calibration', () {
      final repository = _FakeQibla();
      final cubit = QiblaCubit(repository)..start(_istanbul);

      repository.readings.add(const CompassReading(heading: 10, accuracy: 45));
      expect(cubit.state.needsCalibration, isTrue);
      repository.readings.add(const CompassReading(heading: 10, accuracy: 15));
      expect(cubit.state.needsCalibration, isFalse);
      cubit.close();
    });

    test('a phone that sends nothing has no compass', () {
      fakeAsync((async) {
        final cubit = QiblaCubit(_FakeQibla())..start(_istanbul);
        expect(cubit.state.status, CompassStatus.waiting);
        async.elapse(const Duration(seconds: 5));
        expect(cubit.state.status, CompassStatus.unavailable);
        expect(cubit.state.qibla?.bearing, 150, reason: 'the bearing still shows');
        cubit.close();
      });
    });
  });
}
