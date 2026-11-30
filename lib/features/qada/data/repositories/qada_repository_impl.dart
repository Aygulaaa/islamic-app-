import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_local_data_source.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_remote_data_source.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/domain/repositories/qada_repository.dart';

@LazySingleton(as: QadaRepository)
class QadaRepositoryImpl implements QadaRepository {
  final QadaLocalDataSource _local;
  final QadaRemoteDataSource _remote;

  QadaRepositoryImpl(this._local, this._remote);

  @override
  QadaLedger local() => _local.load(_remote.userId) ?? QadaLedger.empty();

  @override
  Future<void> save(QadaLedger ledger) async {
    await _local.save(_remote.userId, ledger);
    unawaited(_push(ledger));
  }

  @override
  Future<QadaLedger?> sync(QadaLedger current) async {
    try {
      final remote = await _remote.fetch();
      if (remote != null && remote.updatedAt.isAfter(current.updatedAt)) {
        await _local.save(_remote.userId, remote);
        return remote;
      }
      if (remote == null && current.isEmpty) return null;
      if (remote == null || current.updatedAt.isAfter(remote.updatedAt)) {
        await _remote.push(current);
      }
    } catch (e) {
      debugPrint('Qada sync skipped: $e'); // Offline: the phone's copy stands.
    }
    return null;
  }

  Future<void> _push(QadaLedger ledger) async {
    try {
      await _remote.push(ledger);
    } catch (e) {
      debugPrint('Qada upload skipped: $e'); // Retried at the next sync.
    }
  }
}
