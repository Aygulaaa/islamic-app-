import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// The bodies whose twilight angles are used to set Fajr and Isha.
enum PrayerMethod {
  muslimWorldLeague,
  karachi,
  ummAlQura,
  egyptian,
  northAmerica,
  dubai,
  kuwait,
  qatar,
  singapore,
  turkey,
  moonsightingCommittee,
}

/// Where prayer times are worked out for, rounded to about a kilometre:
/// precise enough for the times, no more than they need.
class PrayerLocation extends Equatable {
  final double latitude;
  final double longitude;

  const PrayerLocation(this.latitude, this.longitude);

  @override
  List<Object?> get props => [latitude, longitude];
}

class PrayerSettings extends Equatable {
  final PrayerMethod method;

  /// Asr when a shadow is twice an object's length (Hanafi) rather than
  /// once (Shafi'i, Maliki, Hanbali).
  final bool hanafiAsr;

  /// Whether a notification is sent when each prayer's time begins. On
  /// until the reader turns it off or refuses notifications.
  final bool reminders;

  /// Prayers the reader turned the reminder off for.
  final Set<QadaPrayer> muted;

  const PrayerSettings({
    this.method = PrayerMethod.muslimWorldLeague,
    this.hanafiAsr = true,
    this.reminders = true,
    this.muted = const {},
  });

  bool remindsOf(QadaPrayer prayer) => reminders && !muted.contains(prayer);

  PrayerSettings copyWith({
    PrayerMethod? method,
    bool? hanafiAsr,
    bool? reminders,
    Set<QadaPrayer>? muted,
  }) => PrayerSettings(
    method: method ?? this.method,
    hanafiAsr: hanafiAsr ?? this.hanafiAsr,
    reminders: reminders ?? this.reminders,
    muted: muted ?? this.muted,
  );

  @override
  List<Object?> get props => [method, hanafiAsr, reminders, muted];
}
