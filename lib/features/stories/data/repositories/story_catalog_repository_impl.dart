import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/data/datasources/story_local_data_source.dart';
import 'package:islamic_app/features/stories/data/datasources/story_remote_data_source.dart';
import 'package:islamic_app/features/stories/data/parsing/story_catalog_parser.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_catalog_repository.dart';

@LazySingleton(as: StoryCatalogRepository)
class StoryCatalogRepositoryImpl implements StoryCatalogRepository {
  final StoryRemoteDataSource _remote;
  final StoryCacheDataSource _cache;
  final BundledStoryDataSource _bundled;

  StoryCatalogRepositoryImpl(this._remote, this._cache, this._bundled);

  @override
  Future<List<Story>> cached() async {
    final bundled = storiesFromRows(await _bundled.catalog());
    try {
      final rows = await _cache.catalog();
      if (rows != null && rows.isNotEmpty) {
        return withBundledFallbacks(storiesFromRows(rows), bundled);
      }
    } catch (_) {
      // Unreadable cache: show the bundled stories until the next fetch.
    }
    return bundled;
  }

  @override
  Future<List<Story>> fetch() async {
    final rows = await _remote.catalog();
    final bundled = storiesFromRows(await _bundled.catalog());
    // Nothing published yet: the bundled stories keep the library useful.
    if (rows.isEmpty) return bundled;

    await _cache.saveCatalog(rows);
    return withBundledFallbacks(storiesFromRows(rows), bundled);
  }
}
