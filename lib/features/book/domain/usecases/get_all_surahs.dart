import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/repository/book_repository.dart';

@lazySingleton
class GetAllSurahsUseCase {
  final BookRepository repository;

  GetAllSurahsUseCase(this.repository);

  Future<List<Surah>> call() async {
    return await repository.getAllSurahs();
  }
}
