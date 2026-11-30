// lib/features/home/domain/usecases/get_available_translations_usecase.dart
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/translation_entity.dart';
import 'package:islamic_app/features/book/domain/repository/book_repository.dart';

@lazySingleton
class GetAvailableTranslationsUseCase {
  final BookRepository repository;

  GetAvailableTranslationsUseCase(this.repository);

  Future<List<TranslationEntity>> call() async {
    return await repository.getAvailableTranslations();
  }
}
