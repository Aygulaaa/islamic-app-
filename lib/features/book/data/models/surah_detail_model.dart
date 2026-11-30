import 'ayah_model.dart';

class SurahDetailModel {
  final int surahNumber;
  final String surahName;
  final String englishName;
  final List<AyahModel> ayahs;

  const SurahDetailModel({
    required this.surahNumber,
    required this.surahName,
    required this.englishName,
    required this.ayahs,
  });

  /// Constructs complete Surah details from combined translation and audio payloads
  factory SurahDetailModel.fromCombinedData(Map<String, dynamic> payload) {
    final translationData = payload['translationData'] as Map<String, dynamic>;
    final audioData = payload['audioData'] as Map<String, dynamic>;

    final List<dynamic> translationAyahsRaw =
        translationData['ayahs'] as List<dynamic>? ?? [];
    final List<dynamic> audioAyahsRaw =
        audioData['ayahs'] as List<dynamic>? ?? [];

    final List<AyahModel> ayahsList = [];

    for (int i = 0; i < translationAyahsRaw.length; i++) {
      final tAyah = translationAyahsRaw[i] as Map<String, dynamic>;
      final aAyah = (i < audioAyahsRaw.length)
          ? audioAyahsRaw[i] as Map<String, dynamic>
          : <String, dynamic>{};

      ayahsList.add(
        AyahModel.fromCombinedJson(
          translationAyahJson: tAyah,
          audioAyahJson: aAyah,
        ),
      );
    }

    return SurahDetailModel(
      surahNumber: translationData['number'] as int? ?? 0,
      surahName: translationData['name'] as String? ?? '',
      englishName: translationData['englishName'] as String? ?? '',
      ayahs: ayahsList,
    );
  }
}
