import 'dart:async';

import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';

/// A chapter's images on the phone, by remote or bundled path. What the
/// opening scenes show is here when the reader opens; the rest keeps
/// arriving while the reader reads (see [follow]), announced on [arrivals].
class ChapterArt {
  final Map<String, ArtSource> _ready;
  final Set<String> _pending = {};
  final _arrivals = StreamController<String>.broadcast();
  StreamSubscription<AssetFetchProgress>? _downloads;

  ChapterArt([Map<String, ArtSource> ready = const {}]) : _ready = {...ready};

  ArtSource? operator [](String? id) => id == null ? null : _ready[id];

  /// True while [id] is still downloading: the reader keeps the previous
  /// picture up instead of showing the stand-in.
  bool isPending(String? id) => _pending.contains(id);

  /// The path of each image that lands after the reader opened.
  Stream<String> get arrivals => _arrivals.stream;

  /// Takes in [downloads] (fetching the assets at [ids]) as they complete.
  void follow(Iterable<String> ids, Stream<AssetFetchProgress> downloads) {
    _pending.addAll(ids.where((id) => !_ready.containsKey(id)));
    _downloads = downloads.listen(
      (progress) {
        if (progress.latest case final latest?) _land(latest.id, latest.art);
        progress.art?.forEach(_land);
      },
      onDone: () {
        if (_pending.isEmpty) return;
        _pending.clear();
        if (!_arrivals.isClosed) _arrivals.add('');
      },
    );
  }

  void _land(String id, ArtSource? art) {
    final wasPending = _pending.remove(id);
    if (art == null || _ready[id] == art) {
      // Failed: no longer pending, so the reader stops waiting for it.
      if (wasPending && !_arrivals.isClosed) _arrivals.add(id);
      return;
    }
    _ready[id] = art;
    if (!_arrivals.isClosed) _arrivals.add(id);
  }

  /// Stops the downloads still running (the reader closed).
  void dispose() {
    _downloads?.cancel();
    _arrivals.close();
  }
}
