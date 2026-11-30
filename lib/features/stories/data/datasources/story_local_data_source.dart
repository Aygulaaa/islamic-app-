import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/data/datasources/story_remote_data_source.dart';

/// Copies of backend data kept on the phone (a Hive box), so the library and
/// every chapter read once keep working offline.
@lazySingleton
class StoryCacheDataSource {
  static const _boxName = 'stories_cache_v2';
  static const _catalogKey = 'catalog';

  Future<Box<String>> _box() => Hive.openBox<String>(_boxName);

  Future<List<Map<String, dynamic>>?> catalog() async {
    final raw = (await _box()).get(_catalogKey);
    if (raw == null) return null;
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> saveCatalog(List<Map<String, dynamic>> rows) async =>
      (await _box()).put(_catalogKey, jsonEncode(rows));

  Future<RemoteChapter?> chapter(String storyId, int number) async {
    final raw = (await _box()).get(_chapterKey(storyId, number));
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return RemoteChapter(json['document'], (json['version'] as num?)?.toInt() ?? 0);
  }

  Future<void> saveChapter(String storyId, int number, RemoteChapter chapter) async =>
      (await _box()).put(
        _chapterKey(storyId, number),
        jsonEncode({'version': chapter.version, 'document': chapter.document}),
      );

  static String _chapterKey(String storyId, int number) => 'chapter/$storyId/$number';
}

/// Stories shipped inside the app (`assets/stories/catalog.json` and the
/// chapter files it lists): the library before the first sync, and the
/// fallback for chapters the backend doesn't have.
@lazySingleton
class BundledStoryDataSource {
  static const _catalogPath = 'assets/stories/catalog.json';

  Future<List<Map<String, dynamic>>> catalog() async {
    try {
      final json = jsonDecode(await rootBundle.loadString(_catalogPath));
      return ((json as Map)['stories'] as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return const []; // No bundled stories.
    }
  }

  Future<Object?> chapter(String assetPath) async {
    try {
      return jsonDecode(await rootBundle.loadString(assetPath));
    } catch (_) {
      return null;
    }
  }
}
