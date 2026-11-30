import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/data/datasources/story_local_data_source.dart';
import 'package:islamic_app/features/stories/data/datasources/story_remote_data_source.dart';
import 'package:islamic_app/features/stories/data/parsing/story_json_parser.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/repositories/chapter_repository.dart';

/// Chapters come from, in order:
///
/// 1. the phone's cache, when it holds the version the catalogue lists;
/// 2. Supabase (saved to the cache on the way);
/// 3. the phone's cache in any version (offline);
/// 4. the copy bundled with the app.
///
/// A source whose document doesn't parse is skipped like a missing one.
@LazySingleton(as: ChapterRepository)
class ChapterRepositoryImpl implements ChapterRepository {
  static const _timeout = Duration(seconds: 15);

  final StoryRemoteDataSource _remote;
  final StoryCacheDataSource _cache;
  final BundledStoryDataSource _bundled;
  final StoryJsonParser _parser;

  ChapterRepositoryImpl(this._remote, this._cache, this._bundled)
    : _parser = const StoryJsonParser();

  @override
  Future<ChapterScript> load(Story story, int index) async {
    final info = story.chapters[index];

    final cached = await _try('cache', () => _cache.chapter(story.id, info.number));
    if (cached != null && cached.version >= info.version) {
      final script = _parse(cached.document, story, info, 'cache');
      if (script != null) return script;
    }

    final remote = await _try('Supabase', () => _remote.chapter(story.id, info.number).timeout(_timeout));
    if (remote != null) {
      final script = _parse(remote.document, story, info, 'Supabase');
      if (script != null) {
        unawaited(_cache.saveChapter(story.id, info.number, remote));
        return script;
      }
    }

    if (cached != null) {
      final script = _parse(cached.document, story, info, 'cache');
      if (script != null) return script;
    }

    final file = info.bundledFile;
    if (file != null) {
      final script = _parse(await _bundled.chapter(file), story, info, file);
      if (script != null) return script;
    }

    throw ChapterUnavailableException(
      'Chapter ${info.number} of "${story.title}" could not be loaded. '
      'Check your connection and try again.',
    );
  }

  ChapterScript? _parse(Object? document, Story story, ChapterInfo info, String from) {
    if (document == null) return null;
    try {
      final script = _parser.parseChapter(
        document,
        storyId: story.id,
        number: info.number,
        title: info.title,
      );
      for (final warning in script.warnings) {
        debugPrint('Chapter ${info.number} ($from): $warning');
      }
      return script;
    } on FormatException catch (e) {
      debugPrint('Chapter ${info.number} from $from is unusable: ${e.message}');
      return null;
    }
  }

  Future<T?> _try<T>(String source, Future<T?> Function() load) async {
    try {
      return await load();
    } catch (e) {
      debugPrint('Chapter from $source unavailable: $e');
      return null;
    }
  }
}
