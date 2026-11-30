import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A chapter document as stored in the backend, with its version.
class RemoteChapter {
  final Object? document;
  final int version;

  const RemoteChapter(this.document, this.version);
}

/// Stories in Supabase (see
/// `supabase/migrations/20261116000000_story_chapter_documents.sql`):
///
/// - `stories`: one row per story (the library card, and in `wardrobe` the
///   outfits the main character can wear);
/// - `story_chapters`: one row per chapter, holding the whole chapter
///   document in `script` (jsonb), or a path to a JSON file in the `stories`
///   Storage bucket in `script_path`.
@lazySingleton
class StoryRemoteDataSource {
  static const _storageBucket = 'stories';
  static const _catalogColumns =
      'id, title, tagline, description, genre, cover_path, wardrobe, '
      'story_chapters(number, title, version, loader_path, backdrop_path)';

  final SupabaseClient _client;

  StoryRemoteDataSource(this._client);

  /// Published stories with their chapter list (no scripts).
  Future<List<Map<String, dynamic>>> catalog() => _client
      .from('stories')
      .select(_catalogColumns)
      .eq('published', true)
      .order('sort_order', ascending: true)
      .order('title', ascending: true)
      .order('number', ascending: true, referencedTable: 'story_chapters');

  /// The document of chapter [number] of [storyId], or null when the
  /// backend has none.
  Future<RemoteChapter?> chapter(String storyId, int number) async {
    final row = await _client
        .from('story_chapters')
        .select('version, script, script_path')
        .eq('story_id', storyId)
        .eq('number', number)
        .maybeSingle();
    if (row == null) return null;

    final version = (row['version'] as num?)?.toInt() ?? 1;
    final script = row['script'];
    if (script is Map || script is List) return RemoteChapter(script, version);
    if (script is String && script.trim().isNotEmpty) {
      return RemoteChapter(jsonDecode(script), version);
    }

    final path = row['script_path'];
    if (path is String && path.isNotEmpty) {
      final bytes = await _client.storage.from(_storageBucket).download(path);
      return RemoteChapter(jsonDecode(utf8.decode(bytes)), version);
    }
    return null;
  }
}
