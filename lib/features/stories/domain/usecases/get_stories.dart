import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_catalog_repository.dart';

@lazySingleton
class GetStories {
  final StoryCatalogRepository _repository;

  GetStories(this._repository);

  /// The saved copy of the library, available offline and instantly.
  Future<List<Story>> cached() => _repository.cached();

  /// The library fresh from the backend.
  Future<List<Story>> call() => _repository.fetch();
}
