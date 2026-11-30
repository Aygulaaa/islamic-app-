/// One choice the reader made during a chapter run, in order.
class ChapterChoiceRecord {
  /// The chapter the choice was made in (0-based index into story.chapters).
  final int chapter;

  /// The scene that offered the choice.
  final String sceneId;

  /// What the reader picked.
  final String label;

  /// The scene the choice leads to.
  final String next;

  /// When the choice was made.
  final DateTime at;

  const ChapterChoiceRecord({
    required this.chapter,
    required this.sceneId,
    required this.label,
    required this.next,
    required this.at,
  });

  factory ChapterChoiceRecord.fromJson(Map<String, dynamic> json) =>
      ChapterChoiceRecord(
        chapter: json['chapter'] as int,
        sceneId: json['sceneId'] as String,
        label: json['label'] as String,
        next: json['next'] as String,
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
    'chapter': chapter,
    'sceneId': sceneId,
    'label': label,
    'next': next,
    'at': at.toIso8601String(),
  };
}

/// Everything one reading session produced: every choice of every chapter
/// read in it, the story variables at the end, and the chapter that ended it.
///
/// The session lives in local storage while it is being played; when the
/// reader ends a chapter it is saved to Supabase and deleted from the device.
class ChapterResult {
  final String storyId;

  /// The chapter whose end triggered the save (0-based index).
  final int chapter;

  /// True when the reader replayed a chapter before ending.
  final bool replayed;
  final List<ChapterChoiceRecord> choices;

  /// Story variables (stats, flags) as they were when the run ended.
  final Map<String, dynamic> values;

  /// The chapter ending reached, or null when it was ended another way.
  final String? ending;

  const ChapterResult({
    required this.storyId,
    required this.chapter,
    required this.replayed,
    required this.choices,
    required this.values,
    this.ending,
  });
}

/// One story's reading session while it is being played: every choice of
/// every chapter read in it, and whether a chapter was replayed. Kept on the
/// device until a chapter ends and the run is saved as a [ChapterResult].
class ChapterSession {
  final String storyId;
  final bool replayed;
  final List<ChapterChoiceRecord> choices;

  const ChapterSession({
    required this.storyId,
    this.replayed = false,
    this.choices = const [],
  });

  ChapterSession copyWith({bool? replayed, List<ChapterChoiceRecord>? choices}) =>
      ChapterSession(
        storyId: storyId,
        replayed: replayed ?? this.replayed,
        choices: choices ?? this.choices,
      );

  ChapterResult result({
    required int chapter,
    Map<String, dynamic> values = const {},
    String? ending,
  }) => ChapterResult(
    storyId: storyId,
    chapter: chapter,
    replayed: replayed,
    choices: List.of(choices),
    values: values,
    ending: ending,
  );
}
