import 'package:islamic_app/features/stories/domain/entities/story.dart';

/// The library of published stories.
abstract class StoryCatalogRepository {
  /// The copy saved by the last successful [fetch], or the stories bundled
  /// with the app when nothing was saved yet.
  Future<List<Story>> cached();

  /// Published stories from the backend, newest data first.
  Future<List<Story>> fetch();
}
