import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/usecases/get_all_surahs.dart'; // Add this import
import 'package:islamic_app/features/book/domain/usecases/get_available_translation.dart';
import 'package:islamic_app/features/book/domain/usecases/get_surah_detail.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_event.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_state.dart';

@injectable
class BookBloc extends Bloc<BookEvent, BookState> {
  final GetAllSurahsUseCase getAllSurahsUseCase;
  final GetSurahDetailUseCase getSurahDetailUseCase;
  final GetAvailableTranslationsUseCase getAvailableTranslationsUseCase;

  BookBloc(
    this.getAllSurahsUseCase,
    this.getSurahDetailUseCase,
    this.getAvailableTranslationsUseCase,
  ) : super(BookInitialState()) {
    on<FetchAllSurahsEvent>(_onFetchAllSurahs);
    on<FetchAvailableTranslationsEvent>(_onFetchAvailableTranslations);
    on<FetchSurahDetailEvent>(_onFetchSurahDetail);
  }

  Future<void> _onFetchAllSurahs(
    FetchAllSurahsEvent event,
    Emitter<BookState> emit,
  ) async {
    emit(BookLoadingState());
    try {
      final surahs = await getAllSurahsUseCase();
      emit(SurahsLoadedState(surahs));
    } catch (e) {
      emit(BookErrorState(e.toString()));
    }
  }

  Future<void> _onFetchAvailableTranslations(
    FetchAvailableTranslationsEvent event,
    Emitter<BookState> emit,
  ) async {
    emit(BookLoadingState());
    try {
      final translations = await getAvailableTranslationsUseCase();
      emit(TranslationsLoadedState(translations));
    } catch (e) {
      emit(BookErrorState(e.toString()));
    }
  }

  Future<void> _onFetchSurahDetail(
    FetchSurahDetailEvent event,
    Emitter<BookState> emit,
  ) async {
    emit(BookLoadingState());
    try {
      final ayahs = await getSurahDetailUseCase(
        GetSurahDetailParams(
          surahNumber: event.surahNumber,
          translationIdentifier: event.translationIdentifier,
          audioReciter: event.audioReciter,
        ),
      );
      emit(SurahDetailLoadedState(ayahs));
    } catch (e) {
      emit(BookErrorState(e.toString()));
    }
  }
}
