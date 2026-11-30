import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/qibla_repository.dart';

enum CompassStatus { waiting, live, unavailable }

class QiblaState extends Equatable {
  final QiblaDirection? qibla;
  final CompassStatus status;

  /// Smoothed heading of the phone, degrees from true north.
  final double? heading;
  final double? accuracy;

  const QiblaState({this.qibla, this.status = CompassStatus.waiting, this.heading, this.accuracy});

  /// How far to turn to face the Kaaba, -180..180; positive means right.
  double? get turn {
    final qibla = this.qibla;
    final heading = this.heading;
    if (qibla == null || heading == null) return null;
    return _wrap(qibla.bearing - heading);
  }

  /// Within a few degrees of the Qibla.
  bool get facing => (turn?.abs() ?? 180) <= QiblaCubit.facingTolerance;

  /// The phone says its compass is unsure (Android's "low", or iOS beyond
  /// 30°): it wants a figure-eight to calibrate.
  bool get needsCalibration => (accuracy ?? 0) > 30;

  @override
  List<Object?> get props => [qibla, status, heading, accuracy];
}

/// -180..180.
double _wrap(double degrees) => (degrees + 540) % 360 - 180;

/// Points the way to the Kaaba from the phone's heading.
@injectable
class QiblaCubit extends Cubit<QiblaState> {
  /// Degrees either side that count as facing the Qibla.
  static const facingTolerance = 5.0;

  /// Share of each new reading taken in: enough to follow the hand, little
  /// enough to calm the jitter.
  static const _smoothing = 0.25;

  final QiblaRepository _repository;
  StreamSubscription<CompassReading>? _subscription;
  Timer? _noCompass;

  QiblaCubit(this._repository) : super(const QiblaState());

  void start(PrayerLocation location) {
    _subscription?.cancel();
    _noCompass?.cancel();
    emit(QiblaState(qibla: _repository.qibla(location)));

    // A phone without a compass sends nothing at all.
    _noCompass = Timer(const Duration(seconds: 4), () {
      if (state.status == CompassStatus.waiting) {
        emit(QiblaState(qibla: state.qibla, status: CompassStatus.unavailable));
      }
    });
    _subscription = _repository.compass(location).listen(
      _onReading,
      onError: (_) => emit(QiblaState(qibla: state.qibla, status: CompassStatus.unavailable)),
    );
  }

  void _onReading(CompassReading reading) {
    final previous = state.heading;
    // Smoothed along the circle, so 359° → 1° is a small step, not a spin.
    final heading = previous == null
        ? reading.heading
        : (previous + _wrap(reading.heading - previous) * _smoothing) % 360;
    emit(QiblaState(
      qibla: state.qibla,
      status: CompassStatus.live,
      heading: heading,
      accuracy: reading.accuracy,
    ));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    _noCompass?.cancel();
    return super.close();
  }
}
