import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';

/// Where the reader is in a story: the bookmark saved after every beat.
class StoryProgress extends Equatable {
  /// Position in [Story.chapters] (0-based).
  final int chapter;

  /// Scene to resume at; null opens the chapter at its start scene.
  final String? sceneId;

  /// The step of [sceneId] shown next.
  final int step;
  final int completedChapters;

  /// The story variables at the bookmark, carried from chapter to chapter.
  final Map<String, dynamic> values;

  /// The variables each chapter after the first began with (by position in
  /// [Story.chapters]), so a chapter read again or replayed keeps what the
  /// reader chose in the chapters before it.
  final Map<int, Map<String, dynamic>> chapterStarts;

  const StoryProgress({
    required this.chapter,
    this.sceneId,
    this.step = 0,
    this.completedChapters = 0,
    this.values = const {},
    this.chapterStarts = const {},
  });

  bool isFinished(Story story) => completedChapters >= story.chapters.length;

  /// False when the story has since lost chapters, so the bookmark points
  /// past the end; the story then starts over.
  bool fits(Story story) => chapter < story.chapters.length;

  factory StoryProgress.fromJson(Map<String, dynamic> json) => StoryProgress(
    chapter: (json['chapter'] as num?)?.toInt() ?? 0,
    sceneId: json['sceneId'] as String?,
    step: (json['step'] as num?)?.toInt() ?? 0,
    completedChapters: (json['completedChapters'] as num?)?.toInt() ?? 0,
    values: (json['values'] as Map?)?.cast<String, dynamic>() ?? const {},
    chapterStarts: {
      for (final MapEntry(:key, :value) in (json['chapterStarts'] as Map? ?? const {}).entries)
        if (int.tryParse('$key') case final index? when value is Map)
          index: value.cast<String, dynamic>(),
    },
  );

  Map<String, dynamic> toJson() => {
    'chapter': chapter,
    'sceneId': sceneId,
    'step': step,
    'completedChapters': completedChapters,
    'values': values,
    'chapterStarts': {
      for (final MapEntry(:key, :value) in chapterStarts.entries) '$key': value,
    },
  };

  @override
  List<Object?> get props => [chapter, sceneId, step, completedChapters, values, chapterStarts];
}
