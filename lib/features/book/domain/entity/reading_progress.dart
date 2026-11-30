import 'package:equatable/equatable.dart';

/// How far the reader has got in the Quran, and where they left off.
class ReadingProgress extends Equatable {
  /// Surah number → furthest point ever read, as a fraction 0..1 of its
  /// length.
  final Map<int, double> furthest;

  /// Surah number → the ayah (number in the surah) the reader was on when
  /// they last left it; reading picks up there again.
  final Map<int, int> leftOff;

  /// The surah read most recently, for "Continue reading".
  final int? lastSurah;

  const ReadingProgress({
    this.furthest = const {},
    this.leftOff = const {},
    this.lastSurah,
  });

  @override
  List<Object?> get props => [furthest, leftOff, lastSurah];
}
