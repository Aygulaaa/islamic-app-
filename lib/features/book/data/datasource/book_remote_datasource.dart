import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/data/models/translation_model.dart';
import 'package:islamic_app/features/book/data/models/verse_model.dart';
import '../models/surah_model.dart';
import '../models/surah_detail_model.dart';

abstract class BookRemoteDataSource {
  Future<List<SurahModel>> fetchAllSurahs();
  Future<List<TranslationEditionModel>> fetchAvailableTranslations();
  Future<SurahDetailModel> fetchSurahDetail({
    required int surahNumber,
    required String translationIdentifier,
    required String audioReciter,
  });
  Future<VerseModel> fetchVerse(String reference);
}

/// Talks to https://alquran.cloud/api — every response wraps its payload in `data`.
@LazySingleton(as: BookRemoteDataSource)
class BookRemoteDataSourceImpl implements BookRemoteDataSource {
  final Dio _dio;

  BookRemoteDataSourceImpl(this._dio);

  @override
  Future<List<SurahModel>> fetchAllSurahs() async {
    final data = await _get('/surah') as List<dynamic>;

    return data
        .map((json) => SurahModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<TranslationEditionModel>> fetchAvailableTranslations() async {
    final data =
        await _get('/edition', {'format': 'text', 'type': 'translation'})
            as List<dynamic>;

    return data
        .map(
          (json) =>
              TranslationEditionModel.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<SurahDetailModel> fetchSurahDetail({
    required int surahNumber,
    required String translationIdentifier,
    required String audioReciter,
  }) async {
    // One request returns the whole surah in both editions, in the order asked.
    // The reciter edition carries the Uthmani Arabic text plus audio URLs.
    final editions =
        await _get(
              '/surah/$surahNumber/editions/$audioReciter,$translationIdentifier',
            )
            as List<dynamic>;

    return SurahDetailModel.fromCombinedData({
      'audioData': editions[0],
      'translationData': editions[1],
    });
  }

  @override
  Future<VerseModel> fetchVerse(String reference) async {
    final editions =
        await _get('/ayah/$reference/editions/quran-uthmani,en.sahih')
            as List<dynamic>;

    return VerseModel.fromEditions(editions);
  }

  Future<dynamic> _get(String path, [Map<String, dynamic>? query]) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      return response.data['data'];
    } on DioException catch (e) {
      throw ServerException(message: e.message ?? 'Request to $path failed');
    }
  }
}

class ServerException implements Exception {
  final String message;
  ServerException({required this.message});

  @override
  String toString() => 'ServerException: $message';
}
