import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// The qada count: always on the phone, and copied to the reader's account
/// when they are signed in, so it survives a reinstall or a new phone.
abstract class QadaRepository {
  /// The copy on the phone for the signed-in reader (or the guest).
  QadaLedger local();

  /// Saves on the phone straight away, then to the account in the background.
  Future<void> save(QadaLedger ledger);

  /// Compares the phone's copy with the account's: returns the account's when
  /// it is newer (and keeps it on the phone), otherwise uploads [current]
  /// and returns null.
  Future<QadaLedger?> sync(QadaLedger current);
}
