import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_ledger_json.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_local_data_source.dart';
import 'package:islamic_app/features/qada/data/datasources/qada_remote_data_source.dart';
import 'package:islamic_app/features/qada/data/repositories/qada_repository_impl.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRemote implements QadaRemoteDataSource {
  QadaLedger? stored;
  int pushes = 0;
  bool offline = false;

  @override
  String? get userId => 'user-1';

  @override
  Future<QadaLedger?> fetch() async {
    if (offline) throw Exception('offline');
    return stored;
  }

  @override
  Future<void> push(QadaLedger ledger) async {
    if (offline) throw Exception('offline');
    pushes++;
    stored = ledger;
  }
}

void main() {
  group('QadaLedger', () {
    test('missed prayers are added, made up and corrected', () {
      final ledger = QadaLedger.empty()
          .addMissed(QadaPrayer.fajr, 3)
          .makeUp(QadaPrayer.fajr)
          .setOwed(QadaPrayer.isha, -4)
          .makeUp(QadaPrayer.asr);

      expect(ledger.owedFor(QadaPrayer.fajr), 2);
      expect(ledger.madeUpFor(QadaPrayer.fajr), 1);
      expect(ledger.owedFor(QadaPrayer.isha), 0, reason: 'never below zero');
      expect(ledger.madeUpFor(QadaPrayer.asr), 0, reason: 'nothing owed to make up');
      expect(ledger.progress, closeTo(1 / 3, 1e-9));
    });

    test('whole days add one of every counted prayer; Witr can be left out', () {
      final hanafi = QadaLedger.empty().addDays(10);
      expect(hanafi.totalOwed, 60);

      final withoutWitr = QadaLedger.empty().withWitr(false).addDays(10);
      expect(withoutWitr.totalOwed, 50);
      expect(withoutWitr.prayers, isNot(contains(QadaPrayer.witr)));
    });

    test('survives a JSON round trip', () {
      final ledger = QadaLedger.empty().addDays(2).makeUp(QadaPrayer.maghrib).withWitr(false);
      final copy = QadaLedgerJson.decode(QadaLedgerJson.encode(ledger));

      expect(copy.owed, ledger.owed);
      expect(copy.madeUp, ledger.madeUp);
      expect(copy.includeWitr, isFalse);
      expect(copy.updatedAt.toUtc(), ledger.updatedAt.toUtc());
    });

    test('counts read with thin-space thousands', () {
      expect(formatCount(7), '7');
      expect(formatCount(1240), '1 240');
      expect(formatCount(131400), '131 400');
    });
  });

  group('QadaRepositoryImpl', () {
    late SharedPreferences prefs;
    late _FakeRemote remote;
    late QadaRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      remote = _FakeRemote();
      repository = QadaRepositoryImpl(QadaLocalDataSource(prefs), remote);
    });

    test('the newer copy wins: the account’s replaces an older phone copy', () async {
      final old = QadaLedger(owed: const {QadaPrayer.fajr: 1}, updatedAt: DateTime(2026, 1, 1));
      remote.stored = QadaLedger(owed: const {QadaPrayer.fajr: 9}, updatedAt: DateTime(2026, 6, 1));

      final newer = await repository.sync(old);

      expect(newer!.owedFor(QadaPrayer.fajr), 9);
      expect(repository.local().owedFor(QadaPrayer.fajr), 9);
    });

    test('the newer copy wins: a newer phone copy is uploaded', () async {
      remote.stored = QadaLedger(owed: const {QadaPrayer.fajr: 9}, updatedAt: DateTime(2026, 1, 1));
      final phone = QadaLedger(owed: const {QadaPrayer.fajr: 2}, updatedAt: DateTime(2026, 6, 1));

      expect(await repository.sync(phone), isNull);
      expect(remote.stored!.owedFor(QadaPrayer.fajr), 2);
    });

    test('offline: saving still keeps the count on the phone', () async {
      remote.offline = true;
      await repository.save(QadaLedger.empty().addDays(1));

      expect(repository.local().totalOwed, 6);
      expect(await repository.sync(repository.local()), isNull);
    });
  });

  group('QadaCubit', () {
    test('changes offer an undo that restores the previous count', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = QadaCubit(QadaRepositoryImpl(QadaLocalDataSource(prefs), _FakeRemote()));

      cubit.addDays(3);
      cubit.makeUp(QadaPrayer.fajr, 'Fajr');
      expect(cubit.state.lastAction, 'Fajr made up');
      expect(cubit.state.ledger.madeUpFor(QadaPrayer.fajr), 1);

      cubit.undo();
      expect(cubit.state.ledger.madeUpFor(QadaPrayer.fajr), 0);
      expect(cubit.state.ledger.owedFor(QadaPrayer.fajr), 3);
      expect(cubit.state.previous, isNull);
      await cubit.close();
    });
  });
}
