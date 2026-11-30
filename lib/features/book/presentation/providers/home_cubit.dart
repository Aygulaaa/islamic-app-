import 'dart:math';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/usecases/get_all_surahs.dart';
import 'package:islamic_app/features/book/domain/usecases/get_verse.dart';

enum HomeStatus { loading, loaded, error }

class HomeState extends Equatable {
  final HomeStatus status;
  final Verse? verse;
  final Surah? verseSurah;
  final List<Surah> todaysSurahs;

  const HomeState({
    this.status = HomeStatus.loading,
    this.verse,
    this.verseSurah,
    this.todaysSurahs = const [],
  });

  @override
  List<Object?> get props => [status, verse, verseSurah, todaysSurahs];
}

@injectable
class HomeCubit extends Cubit<HomeState> {
  final GetAllSurahsUseCase _getAllSurahs;
  final GetVerseUseCase _getVerse;

  HomeCubit(this._getAllSurahs, this._getVerse) : super(const HomeState());

  /// Short, comforting verses; one is shown per day.
  static const _verseOfTheDay = [
    '13:28',
    '94:6',
    '2:286',
    '65:3',
    '2:152',
    '39:53',
    '3:139',
    '2:186',
    '2:153',
    '40:60',
    '93:5',
    '12:87',
    '50:16',
    '9:40',
    '20:46',
  ];

  Future<void> load() async {
    emit(const HomeState());

    // Seeding by date keeps the picks stable for the whole day.
    final now = DateTime.now();
    final daySeed = now.year * 400 + now.difference(DateTime(now.year)).inDays;

    try {
      final (surahs, verse) = await (
        _getAllSurahs(),
        _getVerse(_verseOfTheDay[daySeed % _verseOfTheDay.length]),
      ).wait;

      final shuffled = [...surahs]..shuffle(Random(daySeed));

      emit(
        HomeState(
          status: HomeStatus.loaded,
          verse: verse,
          verseSurah: surahs.firstWhere((s) => s.number == verse.surahNumber),
          todaysSurahs: shuffled.take(3).toList(),
        ),
      );
    } catch (_) {
      emit(const HomeState(status: HomeStatus.error));
    }
  }
}
