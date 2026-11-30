import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/repository/book_repository.dart';

class GetSurahDetailParams {
  final int surahNumber;
  final String audioReciter;
  final String translationIdentifier;

  GetSurahDetailParams({
    required this.surahNumber,
    this.audioReciter = 'ar.alafasy',
    required this.translationIdentifier,
  });
}

@lazySingleton
class GetSurahDetailUseCase {
  final BookRepository repository;

  GetSurahDetailUseCase(this.repository);

  Future<List<Ayah>> call(GetSurahDetailParams params) async {
    return await repository.getSurahDetail(
      surahNumber: params.surahNumber,
      audioReciter: params.audioReciter,
      translationIdentifier: params.translationIdentifier,
    );
  }
}
