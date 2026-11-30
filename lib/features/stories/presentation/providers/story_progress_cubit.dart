import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_progress.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_progress_repository.dart';

/// Bookmarks for every story, keyed by story id, saved after every beat so
/// the reader picks up at the exact line after the app is closed.
@lazySingleton
class StoryProgressCubit extends Cubit<Map<String, StoryProgress>> {
  final StoryProgressRepository _repository;

  StoryProgressCubit(this._repository) : super(_repository.bookmarks());

  void saveBeat(
    String storyId, {
    required int chapter,
    required String sceneId,
    required int step,
    required Map<String, dynamic> values,
  }) {
    final saved = state[storyId];
    _put(
      storyId,
      StoryProgress(
        chapter: chapter,
        sceneId: sceneId,
        step: step,
        values: values,
        completedChapters: saved?.completedChapters ?? 0,
        chapterStarts: saved?.chapterStarts ?? const {},
      ),
    );
  }

  /// Marks [chapter] read and moves the bookmark to the start of the next
  /// one ([nextScene] when the chapter's flow named where to continue). The
  /// story variables carry over, and are kept as the next chapter's start.
  void completeChapter(
    Story story,
    int chapter, {
    required Map<String, dynamic> values,
    String? nextScene,
  }) {
    final completed = chapter + 1;
    final saved = state[story.id];
    final previous = saved?.completedChapters ?? 0;
    final hasNext = completed < story.chapters.length;
    _put(
      story.id,
      StoryProgress(
        chapter: hasNext ? completed : chapter,
        sceneId: hasNext ? nextScene : null,
        completedChapters: completed > previous ? completed : previous,
        values: values,
        chapterStarts: {
          ...?saved?.chapterStarts,
          if (hasNext) completed: values,
        },
      ),
    );
  }

  void restart(Story story) => _put(story.id, const StoryProgress(chapter: 0));

  void _put(String storyId, StoryProgress progress) {
    final next = {...state, storyId: progress};
    emit(next);
    _repository.saveBookmarks(next);
  }
}
