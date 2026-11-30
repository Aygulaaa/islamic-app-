import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/domain/repositories/qada_repository.dart';

class QadaState extends Equatable {
  final QadaLedger ledger;

  /// The count before the last change, for undo; null when there is nothing
  /// to undo.
  final QadaLedger? previous;

  /// What the last change did, e.g. "Fajr made up".
  final String? lastAction;

  const QadaState({required this.ledger, this.previous, this.lastAction});

  @override
  List<Object?> get props => [ledger, previous, lastAction];
}

/// The qada count shown on Home and on the Qada page.
@lazySingleton
class QadaCubit extends Cubit<QadaState> {
  final QadaRepository _repository;

  QadaCubit(this._repository) : super(QadaState(ledger: _repository.local()));

  /// Reloads the count of whoever is signed in now and merges it with the
  /// account's copy.
  Future<void> reload() async {
    emit(QadaState(ledger: _repository.local()));
    final newer = await _repository.sync(state.ledger);
    if (newer != null) emit(QadaState(ledger: newer));
  }

  void makeUp(QadaPrayer prayer, String name) {
    if (state.ledger.owedFor(prayer) == 0) return;
    _apply(state.ledger.makeUp(prayer), '$name made up');
  }

  void addMissed(QadaPrayer prayer, String name) =>
      _apply(state.ledger.addMissed(prayer), '$name added');

  void addDays(int days) =>
      _apply(state.ledger.addDays(days), days == 1 ? '1 day added' : '$days days added');

  void setOwed(QadaPrayer prayer, int count, String name) =>
      _apply(state.ledger.setOwed(prayer, count), '$name updated');

  void setWitr(bool include) => _apply(state.ledger.withWitr(include), null);

  void clear() => _apply(state.ledger.cleared(), 'Counts cleared');

  void undo() {
    final previous = state.previous;
    if (previous == null) return;
    // Undoing is a change too: it must win over the copy it replaces.
    final restored = QadaLedger(
      owed: previous.owed,
      madeUp: previous.madeUp,
      includeWitr: previous.includeWitr,
      updatedAt: DateTime.now(),
    );
    emit(QadaState(ledger: restored));
    _repository.save(restored);
  }

  /// Forgets the undo offer once it has been on screen long enough.
  void dismissUndo() {
    if (state.previous != null) emit(QadaState(ledger: state.ledger));
  }

  void _apply(QadaLedger next, String? action) {
    emit(QadaState(ledger: next, previous: action == null ? null : state.ledger, lastAction: action));
    _repository.save(next);
  }
}
