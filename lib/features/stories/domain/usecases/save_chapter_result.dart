import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_results_repository.dart';

@lazySingleton
class SaveChapterResult {
  final StoryResultsRepository _repository;

  SaveChapterResult(this._repository);

  /// True when the run reached Supabase; false when the reader was offline.
  Future<bool> call(ChapterResult result) => _repository.save(result);
}
