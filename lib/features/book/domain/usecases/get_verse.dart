import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/repository/book_repository.dart';

@lazySingleton
class GetVerseUseCase {
  final BookRepository repository;

  GetVerseUseCase(this.repository);

  /// [reference] is `surah:ayah`, e.g. `13:28`.
  Future<Verse> call(String reference) async {
    return await repository.getVerse(reference);
  }
}
