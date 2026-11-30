import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_art.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_bundle.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/repositories/chapter_repository.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';

enum ChapterStage { script, art }

sealed class ChapterPreparation {
  const ChapterPreparation();
}

final class PreparingChapter extends ChapterPreparation {
  final ChapterStage stage;

  /// 0..1 over the whole preparation.
  final double progress;

  const PreparingChapter(this.stage, this.progress);
}

final class ChapterReady extends ChapterPreparation {
  final ChapterBundle bundle;

  const ChapterReady(this.bundle);
}

final class ChapterFailed extends ChapterPreparation {
  final String message;

  const ChapterFailed(this.message);
}

/// Gets a chapter ready to read: fetches its script, then downloads the art
/// of the scene the reader opens at and of the scenes right after it,
/// reporting progress on the way. The chapter is ready as soon as those
/// are on the phone; every other image keeps downloading behind the reader,
/// nearest scenes first (see [ChapterArt]).
///
/// Cancelling the subscription stops the work at the next asset.
@lazySingleton
class PrepareChapter {
  /// Share of the progress bar the script download takes.
  static const _scriptShare = 0.15;

  final ChapterRepository _chapters;
  final StoryAssetRepository _assets;

  PrepareChapter(this._chapters, this._assets);

  /// Opens at [fromScene] (a bookmark) or the start scene, with the main
  /// character in [outfit] (an outfit id; the wardrobe's default when null).
  Stream<ChapterPreparation> call(
    Story story,
    int index, {
    String? fromScene,
    String? outfit,
  }) async* {
    yield const PreparingChapter(ChapterStage.script, 0);

    final ChapterScript script;
    try {
      script = await _chapters.load(story, index);
    } on ChapterUnavailableException catch (e) {
      yield ChapterFailed(e.message);
      return;
    }
    yield const PreparingChapter(ChapterStage.art, _scriptShare);

    // The main character's sprites come from the wardrobe: the outfit she
    // wears comes first, the others follow, so changing clothes mid-chapter
    // works offline too.
    final wardrobe = story.wardrobe;
    final worn = wardrobe?.asset(wardrobe.outfit(outfit));
    final plan = script.assetPlan(dressed: {?wardrobe?.character}, from: fromScene);
    final opening = [?worn, ...plan.opening];
    final rest = [
      ...plan.rest,
      ...?wardrobe?.assets.where((asset) => asset != worn),
    ];

    var ready = const <String, ArtSource>{};
    await for (final progress in _assets.fetch(story.id, opening)) {
      yield PreparingChapter(
        ChapterStage.art,
        _scriptShare + (1 - _scriptShare) * progress.fraction,
      );
      ready = progress.art ?? ready;
    }

    // Art an earlier chapter needed and this one doesn't leaves the phone.
    unawaited(_assets.retainOnly(story.id, [...opening, ...rest]));

    final art = ChapterArt(ready);
    if (rest.isNotEmpty) {
      art.follow(
        [for (final asset in rest) ?asset.remotePath ?? asset.bundledPath],
        _assets.fetch(story.id, rest),
      );
    }
    yield ChapterReady(
      ChapterBundle(story: story, chapterIndex: index, script: script, art: art),
    );
  }
}
