import 'package:equatable/equatable.dart';

abstract class BookEvent extends Equatable {
  const BookEvent();

  @override
  List<Object?> get props => [];
}

class FetchAllSurahsEvent extends BookEvent {}

class FetchAvailableTranslationsEvent extends BookEvent {}

class FetchSurahDetailEvent extends BookEvent {
  final int surahNumber;
  final String translationIdentifier;
  final String audioReciter;

  const FetchSurahDetailEvent({
    required this.surahNumber,
    required this.translationIdentifier,
    this.audioReciter = 'ar.alafasy',
  });

  @override
  List<Object?> get props => [surahNumber, translationIdentifier, audioReciter];
}
