import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/entity/translation_entity.dart';

abstract class BookState extends Equatable {
  const BookState();

  @override
  List<Object?> get props => [];
}

class BookInitialState extends BookState {}

class BookLoadingState extends BookState {}

class SurahsLoadedState extends BookState {
  final List<Surah> surahs;

  const SurahsLoadedState(this.surahs);

  @override
  List<Object?> get props => [surahs];
}

class TranslationsLoadedState extends BookState {
  final List<TranslationEntity> translations;

  const TranslationsLoadedState(this.translations);

  @override
  List<Object?> get props => [translations];
}

class SurahDetailLoadedState extends BookState {
  final List<Ayah> ayahs;

  const SurahDetailLoadedState(this.ayahs);

  @override
  List<Object?> get props => [ayahs];
}

class BookErrorState extends BookState {
  final String message;

  const BookErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
