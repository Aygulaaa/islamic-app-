import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/entity/translation_entity.dart';

abstract class BookRepository {
  Future<List<Surah>> getAllSurahs();

  Future<List<TranslationEntity>> getAvailableTranslations();

  Future<List<Ayah>> getSurahDetail({
    required int surahNumber,
    required String translationIdentifier,
    String audioReciter = 'ar.alafasy',
  });

  Future<Verse> getVerse(String reference);
}
