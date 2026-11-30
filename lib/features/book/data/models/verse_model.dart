class VerseModel {
  final int surahNumber;
  final String surahEnglishName;
  final int numberInSurah;
  final String arabicText;
  final String translatedText;

  const VerseModel({
    required this.surahNumber,
    required this.surahEnglishName,
    required this.numberInSurah,
    required this.arabicText,
    required this.translatedText,
  });

  /// Expects `[arabicEdition, translationEdition]` from `/ayah/{ref}/editions/...`
  factory VerseModel.fromEditions(List<dynamic> editions) {
    final arabic = editions[0] as Map<String, dynamic>;
    final translation = editions[1] as Map<String, dynamic>;
    final surah = arabic['surah'] as Map<String, dynamic>? ?? {};

    return VerseModel(
      surahNumber: surah['number'] as int? ?? 0,
      surahEnglishName: surah['englishName'] as String? ?? '',
      numberInSurah: arabic['numberInSurah'] as int? ?? 0,
      arabicText: arabic['text'] as String? ?? '',
      translatedText: translation['text'] as String? ?? '',
    );
  }
}
