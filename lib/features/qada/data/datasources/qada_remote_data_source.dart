import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_ledger_json.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The `qada_ledgers` table (see
/// `supabase/migrations/20261116000100_create_qada_ledgers.sql`): one row per
/// account, readable and writable only by its owner.
@lazySingleton
class QadaRemoteDataSource {
  final SupabaseClient _client;

  QadaRemoteDataSource(this._client);

  String? get userId => _client.auth.currentUser?.id;

  Future<QadaLedger?> fetch() async {
    final id = userId;
    if (id == null) return null;
    final row = await _client.from('qada_ledgers').select().eq('user_id', id).maybeSingle();
    return row == null ? null : QadaLedgerJson.decode(row);
  }

  Future<void> push(QadaLedger ledger) async {
    final id = userId;
    if (id == null) return;
    await _client.from('qada_ledgers').upsert({
      'user_id': id,
      ...QadaLedgerJson.encode(ledger),
    });
  }
}
