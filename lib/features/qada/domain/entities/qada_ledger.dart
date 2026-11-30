import 'package:equatable/equatable.dart';

/// The obligatory prayers a missed one can be made up for. Witr is wajib in
/// the Hanafi school and can be switched off for other schools.
enum QadaPrayer { fajr, dhuhr, asr, maghrib, isha, witr }

/// The reader's qada count: how many of each prayer they still owe, and how
/// many they have made up so far.
class QadaLedger extends Equatable {
  final Map<QadaPrayer, int> owed;
  final Map<QadaPrayer, int> madeUp;
  final bool includeWitr;

  /// When the counts last changed; the newer copy wins when the phone and
  /// the account disagree.
  final DateTime updatedAt;

  const QadaLedger({
    this.owed = const {},
    this.madeUp = const {},
    this.includeWitr = true,
    required this.updatedAt,
  });

  factory QadaLedger.empty() => QadaLedger(updatedAt: DateTime.fromMillisecondsSinceEpoch(0));

  bool get isEmpty => totalOwed == 0 && totalMadeUp == 0;

  List<QadaPrayer> get prayers => includeWitr
      ? QadaPrayer.values
      : [for (final p in QadaPrayer.values) if (p != QadaPrayer.witr) p];

  int owedFor(QadaPrayer prayer) => owed[prayer] ?? 0;

  int madeUpFor(QadaPrayer prayer) => madeUp[prayer] ?? 0;

  int get totalOwed => prayers.fold(0, (sum, p) => sum + owedFor(p));

  int get totalMadeUp => prayers.fold(0, (sum, p) => sum + madeUpFor(p));

  /// Share of all counted prayers already made up (0..1).
  double get progress {
    final all = totalOwed + totalMadeUp;
    return all == 0 ? 0 : totalMadeUp / all;
  }

  /// One more missed [prayer] to make up (or [count] of them).
  QadaLedger addMissed(QadaPrayer prayer, [int count = 1]) =>
      _with(owed: {...owed, prayer: owedFor(prayer) + count});

  /// One owed [prayer] prayed: it moves from owed to made up.
  QadaLedger makeUp(QadaPrayer prayer) {
    if (owedFor(prayer) == 0) return this;
    return _with(
      owed: {...owed, prayer: owedFor(prayer) - 1},
      madeUp: {...madeUp, prayer: madeUpFor(prayer) + 1},
    );
  }

  /// [days] whole days missed: one of every counted prayer per day.
  QadaLedger addDays(int days) => _with(
    owed: {...owed, for (final p in prayers) p: owedFor(p) + days},
  );

  /// Corrects the owed count of [prayer] to exactly [count].
  QadaLedger setOwed(QadaPrayer prayer, int count) =>
      _with(owed: {...owed, prayer: count < 0 ? 0 : count});

  QadaLedger withWitr(bool include) => QadaLedger(
    owed: owed,
    madeUp: madeUp,
    includeWitr: include,
    updatedAt: DateTime.now(),
  );

  QadaLedger cleared() => QadaLedger(includeWitr: includeWitr, updatedAt: DateTime.now());

  QadaLedger _with({Map<QadaPrayer, int>? owed, Map<QadaPrayer, int>? madeUp}) => QadaLedger(
    owed: owed ?? this.owed,
    madeUp: madeUp ?? this.madeUp,
    includeWitr: includeWitr,
    updatedAt: DateTime.now(),
  );

  @override
  List<Object?> get props => [owed, madeUp, includeWitr, updatedAt];
}
