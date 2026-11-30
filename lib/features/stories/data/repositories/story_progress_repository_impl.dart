import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:islamic_app/features/stories/domain/entities/story_progress.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bookmarks (one JSON document for all stories) and sessions (one per
/// story) in SharedPreferences.
@LazySingleton(as: StoryProgressRepository)
class StoryProgressRepositoryImpl implements StoryProgressRepository {
  static const _bookmarksKey = 'story_progress';
  static const _sessionPrefix = 'chapter_session_';

  final SharedPreferences _prefs;

  StoryProgressRepositoryImpl(this._prefs);

  @override
  Map<String, StoryProgress> bookmarks() {
    final raw = _prefs.getString(_bookmarksKey);
    if (raw == null) return const {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (id, value) => MapEntry(id, StoryProgress.fromJson(value as Map<String, dynamic>)),
      );
    } catch (_) {
      return const {}; // Unreadable: start fresh rather than crash.
    }
  }

  @override
  Future<void> saveBookmarks(Map<String, StoryProgress> bookmarks) => _prefs.setString(
    _bookmarksKey,
    jsonEncode(bookmarks.map((id, progress) => MapEntry(id, progress.toJson()))),
  );

  @override
  Map<String, ChapterSession> sessions() {
    final sessions = <String, ChapterSession>{};
    for (final key in _prefs.getKeys().where((k) => k.startsWith(_sessionPrefix))) {
      try {
        final json = jsonDecode(_prefs.getString(key)!) as Map<String, dynamic>;
        final storyId = key.substring(_sessionPrefix.length);
        sessions[storyId] = ChapterSession(
          storyId: storyId,
          replayed: json['replayed'] as bool? ?? false,
          choices: [
            for (final choice in json['choices'] as List? ?? const [])
              ChapterChoiceRecord.fromJson(choice as Map<String, dynamic>),
          ],
        );
      } catch (_) {
        // Unreadable session: it starts over.
      }
    }
    return sessions;
  }

  @override
  Future<void> saveSession(ChapterSession session) => _prefs.setString(
    '$_sessionPrefix${session.storyId}',
    jsonEncode({
      'replayed': session.replayed,
      'choices': [for (final choice in session.choices) choice.toJson()],
    }),
  );

  @override
  Future<void> deleteSession(String storyId) => _prefs.remove('$_sessionPrefix$storyId');
}
