import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/data/datasource/book_remote_datasource.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/domain/entity/translation_entity.dart';
import 'package:islamic_app/features/book/domain/repository/book_repository.dart';

@LazySingleton(as: BookRepository)
class BookRepositoryImpl implements BookRepository {
  final BookRemoteDataSource remoteDataSource;

  BookRepositoryImpl(this.remoteDataSource);

  // The surah list never changes, so fetch it once per app session.
  List<Surah>? _surahs;

  static final _htmlExp = RegExp(r'<[^>]*>', multiLine: true);

  @override
  Future<List<Surah>> getAllSurahs() async {
    if (_surahs != null) return _surahs!;

    try {
      final models = await remoteDataSource.fetchAllSurahs();

      return _surahs = models.map((model) {
        return Surah(
          number: model.number,
          name: model.name,
          englishName: model.englishName,
          englishTranslation: model.englishNameTranslation,
          numberOfAyahs: model.numberOfAyahs,
          revelationType: model.revelationType,
        );
      }).toList();
    } on ServerException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('An unexpected error occurred while loading Surahs.');
    }
  }

  @override
  Future<List<TranslationEntity>> getAvailableTranslations() async {
    try {
      final models = await remoteDataSource.fetchAvailableTranslations();

      // Maps TranslationEditionModel -> TranslationOption entity
      return models.map((model) {
        return TranslationEntity(
          identifier: model.identifier,
          language: model.englishName.isNotEmpty
              ? model.englishName
              : model.language,
          name: model.name,
          englishName: model.englishName,
        );
      }).toList();
    } on ServerException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(
        'An unexpected error occurred while fetching translations.',
      );
    }
  }

  @override
  Future<List<Ayah>> getSurahDetail({
    required int surahNumber,
    required String translationIdentifier,
    String audioReciter = 'ar.alafasy',
  }) async {
    try {
      final surahDetailModel = await remoteDataSource.fetchSurahDetail(
        surahNumber: surahNumber,
        translationIdentifier: translationIdentifier,
        audioReciter: audioReciter,
      );

      return surahDetailModel.ayahs.map((model) {
        return Ayah(
          numberInSurah: model.numberInSurah,
          text: _cleanArabic(
            model.arabicText,
            // Al-Fatiha is the only surah where the Bismillah is ayah 1 itself.
            stripBismillah: surahNumber != 1 && model.numberInSurah == 1,
          ),
          translation: model.translatedText.replaceAll(_htmlExp, ''),
          audioUrl: model.audioUrl ?? '',
        );
      }).toList();
    } on ServerException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to load details for Surah $surahNumber.');
    }
  }

  @override
  Future<Verse> getVerse(String reference) async {
    try {
      final model = await remoteDataSource.fetchVerse(reference);

      return Verse(
        surahNumber: model.surahNumber,
        surahEnglishName: model.surahEnglishName,
        numberInSurah: model.numberInSurah,
        text: _cleanArabic(model.arabicText, stripBismillah: false),
        translation: model.translatedText.replaceAll(_htmlExp, ''),
      );
    } on ServerException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to load verse $reference.');
    }
  }

  /// The API prefixes ayah 1 of every surah with the Bismillah (4 words),
  /// and Al-Fatiha's text starts with an invisible BOM character.
  /// Surahs 95 and 97 spell the first word with a shadda, hence `contains`.
  String _cleanArabic(String text, {required bool stripBismillah}) {
    final clean = text.replaceAll('﻿', '').trim();
    if (!stripBismillah) return clean;

    final words = clean.split(' ');
    if (words.length > 4 && words.first.contains('سْمِ')) {
      return words.skip(4).join(' ');
    }
    return clean;
  }
}
