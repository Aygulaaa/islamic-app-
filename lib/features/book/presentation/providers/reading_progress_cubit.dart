import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/reading_progress.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/repository/reading_progress_repository.dart';

/// The furthest point read in every surah (0..1) and where the reader left
/// off, shared by the surah list and the reading screen.
@lazySingleton
class ReadingProgressCubit extends Cubit<ReadingProgress> {
  final ReadingProgressRepository _repository;
  Timer? _saveTimer;

  ReadingProgressCubit(this._repository) : super(_repository.load());

  /// The reader is [fraction] of the way through [surah]; only progress
  /// further than before is kept.
  void record(int surah, double fraction) {
    final value = fraction.clamp(0.0, 1.0);
    final previous = state.furthest[surah] ?? 0;
    // Small steps are skipped so scrolling doesn't rebuild every frame,
    // except the very end, which must count as finished.
    if (value <= previous || (value - previous < 0.01 && value < 1)) return;

    _update(ReadingProgress(
      furthest: {...state.furthest, surah: value},
      leftOff: state.leftOff,
      lastSurah: state.lastSurah,
    ));
  }

  /// The reader is now at [ayah] (number in the surah) of [surah], scrolling
  /// either way; the surah opens there next time.
  void leaveOff(int surah, int ayah) {
    if (state.leftOff[surah] == ayah && state.lastSurah == surah) return;

    _update(ReadingProgress(
      furthest: state.furthest,
      leftOff: {...state.leftOff, surah: ayah},
      lastSurah: surah,
    ));
  }

  /// Writes pending progress now, e.g. when the reading screen closes.
  void flush() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _repository.save(state);
    }
  }

  /// Share of the whole Quran read, weighting each surah by its length.
  double overall(List<Surah> surahs) {
    var read = 0.0;
    var total = 0;
    for (final surah in surahs) {
      read += (state.furthest[surah.number] ?? 0) * surah.numberOfAyahs;
      total += surah.numberOfAyahs;
    }
    return total == 0 ? 0 : read / total;
  }

  void _update(ReadingProgress next) {
    emit(next);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () => _repository.save(state));
  }

  @override
  Future<void> close() {
    _saveTimer?.cancel();
    _repository.save(state);
    return super.close();
  }
}
