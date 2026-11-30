import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// JSON shape shared by the phone copy and the `qada_ledgers` table:
/// `{ "owed": {"fajr": 3, ...}, "made_up": {...}, "include_witr": true,
/// "updated_at": "..." }`.
abstract final class QadaLedgerJson {
  static Map<String, dynamic> encode(QadaLedger ledger) => {
    'owed': _counts(ledger.owed),
    'made_up': _counts(ledger.madeUp),
    'include_witr': ledger.includeWitr,
    'updated_at': ledger.updatedAt.toUtc().toIso8601String(),
  };

  static QadaLedger decode(Map<String, dynamic> json) => QadaLedger(
    owed: _parseCounts(json['owed']),
    madeUp: _parseCounts(json['made_up']),
    includeWitr: json['include_witr'] as bool? ?? true,
    updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  static Map<String, int> _counts(Map<QadaPrayer, int> counts) => {
    for (final MapEntry(:key, :value) in counts.entries) key.name: value,
  };

  static Map<QadaPrayer, int> _parseCounts(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final prayer in QadaPrayer.values)
        if (raw[prayer.name] case final num count) prayer: count.toInt(),
    };
  }
}
