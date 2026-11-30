import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

/// One asset [StoryAssetRepository.fetch] has just handled: its remote or
/// bundled path, and what to draw for it (null when it couldn't be fetched).
class FetchedAsset {
  final String id;
  final ArtSource? art;

  const FetchedAsset(this.id, this.art);
}

/// Progress of [StoryAssetRepository.fetch]: [done] of [total] assets handled, and
/// once finished, what to draw for each one.
class AssetFetchProgress {
  final int done;
  final int total;

  /// Set on the last event: remote/bundled path → art on the phone.
  final Map<String, ArtSource>? art;

  /// The asset that completed with this event, so art can be shown as soon
  /// as it lands instead of when the whole batch is done.
  final FetchedAsset? latest;

  const AssetFetchProgress(this.done, this.total, [this.art, this.latest]);

  double get fraction => total == 0 ? 1 : done / total;
}

/// Story art on the phone: downloaded from the asset bucket once, read from
/// disk afterwards.
abstract class StoryAssetRepository {
  /// Makes sure every asset of [assets] is on the phone, downloading what is
  /// missing. Never fails: an asset that can't be fetched falls back to its
  /// bundled copy, or is left out of the final map.
  Stream<AssetFetchProgress> fetch(String storyId, List<StoryAsset> assets);

  /// Deletes [storyId]'s downloaded files that [assets] doesn't need.
  Future<void> retainOnly(String storyId, List<StoryAsset> assets);

  /// Deletes every file [storyId] downloaded.
  Future<void> purge(String storyId);

  /// A URL to show [remotePath] straight from the bucket (covers, loaders),
  /// or null when the bucket isn't configured.
  Future<Uri?> urlFor(String remotePath);
}
