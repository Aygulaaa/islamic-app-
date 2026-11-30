class AyahModel {
  final int number;
  final int numberInSurah;
  final String arabicText;
  final String translatedText;
  final String? audioUrl;
  final int juz;
  final int page;

  const AyahModel({
    required this.number,
    required this.numberInSurah,
    required this.arabicText,
    required this.translatedText,
    this.audioUrl,
    required this.juz,
    required this.page,
  });

  /// Combines Arabic text JSON, Translation JSON, and optional Audio JSON
  factory AyahModel.fromCombinedJson({
    required Map<String, dynamic> translationAyahJson,
    required Map<String, dynamic> audioAyahJson,
  }) {
    return AyahModel(
      number: translationAyahJson['number'] as int? ?? 0,
      numberInSurah: translationAyahJson['numberInSurah'] as int? ?? 0,
      arabicText: audioAyahJson['text'] as String? ?? '',
      translatedText: translationAyahJson['text'] as String? ?? '',
      audioUrl: audioAyahJson['audio'] as String?,
      juz: translationAyahJson['juz'] as int? ?? 1,
      page: translationAyahJson['page'] as int? ?? 1,
    );
  }
}
