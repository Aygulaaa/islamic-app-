import 'package:flutter/foundation.dart';
import 'package:islamic_app/features/stories/data/parsing/json_fields.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/wardrobe.dart';

/// Turns catalogue rows (Supabase `stories` with nested `story_chapters`, or
/// the bundled `catalog.json`) into [Story]s. A row without an id or title is
/// left out; a story without chapters too, since there is nothing to read.
List<Story> storiesFromRows(List<Map<String, dynamic>> rows) => [
  for (final row in rows) ?_story(row),
];

/// [remote] with the bundled chapter files of [bundled] attached, so a
/// chapter the backend can't serve still opens from the app's own copy.
/// Stories that only exist in the bundle are not added.
List<Story> withBundledFallbacks(List<Story> remote, List<Story> bundled) {
  final bundledById = {for (final story in bundled) story.id: story};
  return [
    for (final story in remote)
      if (bundledById[story.id] case final local?)
        Story(
          id: story.id,
          title: story.title,
          tagline: story.tagline,
          description: story.description,
          genre: story.genre,
          coverPath: story.coverPath,
          coverFallback: story.coverFallback ?? local.coverFallback,
          wardrobe: story.wardrobe ?? local.wardrobe,
          chapters: [
            for (final chapter in story.chapters)
              ChapterInfo(
                number: chapter.number,
                title: chapter.title,
                version: chapter.version,
                loaderPath: chapter.loaderPath,
                backdropPath: chapter.backdropPath,
                bundledFile: local.chapters
                    .where((c) => c.number == chapter.number)
                    .firstOrNull
                    ?.bundledFile,
              ),
          ],
        )
      else
        story,
  ];
}

Story? _story(Map<String, dynamic> row) {
  final fields = JsonFields(row);
  final id = fields.string(['id', 'story_id', 'slug']);
  final title = fields.string(['title', 'name']);
  if (id == null || title == null) {
    debugPrint('Story row without id or title is hidden: $row');
    return null;
  }

  final chapters = [
    for (final (index, raw) in fields.list(['story_chapters', 'chapters']).indexed)
      _chapter(JsonFields(raw), index),
  ]..sort((a, b) => a.number.compareTo(b.number));
  if (chapters.isEmpty) {
    debugPrint('Story "$id" is hidden: it has no chapters');
    return null;
  }

  return Story(
    id: id,
    title: title,
    tagline: fields.string(['tagline', 'subtitle']) ?? '',
    description: fields.string(['description', 'summary']) ?? '',
    genre: fields.string(['genre', 'category']) ?? '',
    coverPath: fields.string(['cover_path', 'cover']),
    coverFallback: fields.string(['cover_fallback']),
    chapters: chapters,
    wardrobe: _wardrobe(id, fields.object(['wardrobe', 'outfits_of'])),
  );
}

/// `{ "character": "aylin", "character_name": "Aylin", "default": "knit",
/// "outfits": [{ "id", "name", "path" }] }`; null without a character or a single usable outfit.
Wardrobe? _wardrobe(String storyId, JsonFields fields) {
  if (fields.isEmpty) return null;
  final character = fields.string(['character', 'for', 'who']);
  final outfits = [
    for (final raw in fields.list(['outfits', 'looks', 'items']))
      if (JsonFields(raw) case final outfit
          when outfit.string(['id']) != null && outfit.string(['path', 'sprite', 'image']) != null)
        Outfit(
          id: outfit.string(['id'])!,
          name: outfit.string(['name', 'title', 'label']) ?? outfit.string(['id'])!,
          remotePath: outfit.string(['path', 'sprite', 'image'])!,
        ),
  ];
  if (character == null || outfits.isEmpty) {
    debugPrint('Story "$storyId": wardrobe ignored, it needs a character and an outfit');
    return null;
  }
  return Wardrobe(
    character: character,
    characterName: fields.string(['character_name', 'name']) ??
        character[0].toUpperCase() + character.substring(1),
    outfits: outfits,
    defaultId: fields.string(['default', 'default_outfit']),
  );
}

ChapterInfo _chapter(JsonFields fields, int index) {
  final number = fields.integer(['number', 'chapter', 'index']) ?? index + 1;
  return ChapterInfo(
    number: number,
    title: fields.string(['title', 'name']) ?? 'Chapter $number',
    version: fields.integer(['version']) ?? 1,
    loaderPath: fields.string(['loader_path', 'loader', 'lottie']),
    backdropPath: fields.string(['backdrop_path', 'backdrop', 'loading_media', 'loading_image']),
    bundledFile: fields.string(['file', 'bundled_file']),
  );
}
