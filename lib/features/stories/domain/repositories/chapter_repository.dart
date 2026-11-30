import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';

class ChapterUnavailableException implements Exception {
  final String message;

  const ChapterUnavailableException(this.message);

  @override
  String toString() => message;
}

/// Chapter scripts, one document per chapter.
abstract class ChapterRepository {
  /// The script of chapter [index] of [story]: fresh from the backend when
  /// online, else the copy cached on the phone, else the bundled one.
  ///
  /// Throws [ChapterUnavailableException] when none of them exists.
  Future<ChapterScript> load(Story story, int index);
}
