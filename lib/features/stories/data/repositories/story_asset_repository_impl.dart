import 'dart:async';
import 'dart:collection';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/data/datasources/backblaze/b2_url_builder.dart';
import 'package:islamic_app/features/stories/data/datasources/story_file_store.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';

@LazySingleton(as: StoryAssetRepository)
class StoryAssetRepositoryImpl implements StoryAssetRepository {
  /// Downloads running at once.
  static const _parallel = 4;

  final StoryFileStore _files;
  final B2UrlBuilder _urls;

  StoryAssetRepositoryImpl(this._files, this._urls);

  @override
  Stream<AssetFetchProgress> fetch(String storyId, List<StoryAsset> assets) {
    var cancelled = false;
    late final StreamController<AssetFetchProgress> controller;

    Future<void> run() async {
      final queue = Queue.of(assets);
      final art = <String, ArtSource>{};
      var done = 0;
      controller.add(AssetFetchProgress(0, assets.length));

      Future<void> worker() async {
        while (!cancelled && queue.isNotEmpty) {
          final asset = queue.removeFirst();
          final source = await _resolve(storyId, asset);
          final id = asset.remotePath ?? asset.bundledPath;
          if (source != null && id != null) art[id] = source;
          done++;
          if (!cancelled) {
            controller.add(
              AssetFetchProgress(
                done,
                assets.length,
                null,
                id == null ? null : FetchedAsset(id, source),
              ),
            );
          }
        }
      }

      await Future.wait([for (var i = 0; i < _parallel; i++) worker()]);
      if (!cancelled) controller.add(AssetFetchProgress(done, assets.length, art));
      await controller.close();
    }

    controller = StreamController<AssetFetchProgress>(
      onListen: run,
      onCancel: () => cancelled = true,
    );
    return controller.stream;
  }

  /// The downloaded file, else a fresh download, else the bundled copy.
  Future<ArtSource?> _resolve(String storyId, StoryAsset asset) async {
    final remotePath = asset.remotePath;
    if (remotePath != null) {
      final saved = await _files.file(storyId, remotePath);
      if (saved != null) return FileArt(saved.path);

      final url = await _urls.url(remotePath);
      if (url != null) {
        final downloaded = await _files.download(storyId, remotePath, url);
        if (downloaded != null) return FileArt(downloaded.path);
      }
    }
    final bundled = asset.bundledPath;
    return bundled == null ? null : BundledArt(bundled);
  }

  @override
  Future<void> retainOnly(String storyId, List<StoryAsset> assets) =>
      _files.retainOnly(storyId, {for (final a in assets) ?a.remotePath});

  @override
  Future<void> purge(String storyId) => _files.purge(storyId);

  @override
  Future<Uri?> urlFor(String remotePath) => _urls.url(remotePath);
}
