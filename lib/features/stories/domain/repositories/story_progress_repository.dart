import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:islamic_app/features/stories/domain/entities/story_progress.dart';

/// Bookmarks and in-progress reading sessions, kept on the device.
abstract class StoryProgressRepository {
  Map<String, StoryProgress> bookmarks();

  Future<void> saveBookmarks(Map<String, StoryProgress> bookmarks);

  Map<String, ChapterSession> sessions();

  Future<void> saveSession(ChapterSession session);

  Future<void> deleteSession(String storyId);
}
