import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';

/// Saves what the reader did in a story: every choice of the session and the
/// final variables, written to Supabase when a chapter ends.
abstract class StoryResultsRepository {
  /// True when the run reached Supabase; false when the reader was offline —
  /// the local copy of the run is then kept so it can be retried.
  Future<bool> save(ChapterResult result);
}
