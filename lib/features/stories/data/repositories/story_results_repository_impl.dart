import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/data/datasources/story_results_remote_data_source.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_results_repository.dart';

@LazySingleton(as: StoryResultsRepository)
class StoryResultsRepositoryImpl implements StoryResultsRepository {
  final StoryResultsRemoteDataSource _remote;

  StoryResultsRepositoryImpl(this._remote);

  @override
  Future<bool> save(ChapterResult result) async {
    try {
      return await _remote.save(result);
    } catch (_) {
      return false; // Offline or schema missing: the session stays local.
    }
  }
}
