// domain/entities/surah.dart
class Surah {
  final int number;
  final String name;
  final String englishName;
  final String englishTranslation;
  final int numberOfAyahs;
  final String revelationType;

  const Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishTranslation,
    required this.numberOfAyahs,
    required this.revelationType,
  });
}

class Ayah {
  final int numberInSurah;
  final String text;
  final String translation;
  final String audioUrl;

  const Ayah({
    required this.numberInSurah,
    required this.text,
    required this.translation,
    required this.audioUrl,
  });
}

/// A single verse looked up by reference, e.g. the verse of the day.
class Verse {
  final int surahNumber;
  final String surahEnglishName;
  final int numberInSurah;
  final String text;
  final String translation;

  const Verse({
    required this.surahNumber,
    required this.surahEnglishName,
    required this.numberInSurah,
    required this.text,
    required this.translation,
  });

  String get reference => '$surahNumber:$numberInSurah';
}
