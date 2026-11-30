import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// The five daily prayers, in the order of the day.
const dailyPrayers = [
  QadaPrayer.fajr,
  QadaPrayer.dhuhr,
  QadaPrayer.asr,
  QadaPrayer.maghrib,
  QadaPrayer.isha,
];

/// The time in which one prayer is due: from [start] until [end], when it
/// must be done by. Fajr ends at sunrise, Dhuhr when Asr begins, Asr at
/// sunset, Maghrib when Isha begins and Isha at the next Fajr.
class PrayerWindow extends Equatable {
  final QadaPrayer prayer;
  final DateTime start;
  final DateTime end;

  const PrayerWindow({required this.prayer, required this.start, required this.end});

  bool contains(DateTime time) => !time.isBefore(start) && time.isBefore(end);

  /// Share of the window already gone at [time] (0..1).
  double elapsed(DateTime time) {
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 1;
    return (time.difference(start).inSeconds / total).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [prayer, start, end];
}

/// One day's prayers, plus sunrise, which closes Fajr.
class PrayerDay extends Equatable {
  final DateTime date;
  final DateTime sunrise;

  /// Fajr to Isha; Isha's window runs into the next morning.
  final List<PrayerWindow> windows;

  const PrayerDay({required this.date, required this.sunrise, required this.windows});

  @override
  List<Object?> get props => [date, sunrise, windows];
}
