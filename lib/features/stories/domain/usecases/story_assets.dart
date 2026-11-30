import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';

/// A URL for showing one bucket file directly, e.g. a story cover.
@lazySingleton
class ResolveAssetUrl {
  final StoryAssetRepository _repository;

  ResolveAssetUrl(this._repository);

  Future<Uri?> call(String remotePath) => _repository.urlFor(remotePath);
}

/// Removes everything a story downloaded, once the reader is done with it.
@lazySingleton
class ReleaseStoryAssets {
  final StoryAssetRepository _repository;

  ReleaseStoryAssets(this._repository);

  Future<void> call(String storyId) => _repository.purge(storyId);
}

/// Brings every outfit of a story's wardrobe onto the phone, for the outfit
/// picker. Already downloaded outfits are read from disk; the chapters keep
/// them (see `PrepareChapter`).
@lazySingleton
class FetchOutfitArt {
  final StoryAssetRepository _repository;

  FetchOutfitArt(this._repository);

  Stream<AssetFetchProgress> call(Story story) {
    final wardrobe = story.wardrobe;
    if (wardrobe == null) return Stream.value(const AssetFetchProgress(0, 0, {}));
    return _repository.fetch(story.id, wardrobe.assets);
  }
}
