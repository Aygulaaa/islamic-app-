import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_ledger_json.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The qada count in SharedPreferences, one copy per account (and one for
/// guests), so two people sharing a phone never mix their counts.
@lazySingleton
class QadaLocalDataSource {
  final SharedPreferences _prefs;

  QadaLocalDataSource(this._prefs);

  static String _key(String? userId) => 'qada_ledger_${userId ?? 'guest'}';

  QadaLedger? load(String? userId) {
    final raw = _prefs.getString(_key(userId));
    if (raw == null) return null;
    try {
      return QadaLedgerJson.decode(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String? userId, QadaLedger ledger) =>
      _prefs.setString(_key(userId), jsonEncode(QadaLedgerJson.encode(ledger)));
}
