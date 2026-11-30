import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';

/// Where the reader is in a chapter and what the story variables hold.
///
/// Stats and plain variables share one namespace; stats are clamped to their
/// declared range whenever they change.
class StoryState {
  final ChapterScript script;
  String sceneId;

  /// The step of [sceneId] shown next.
  int stepIndex;
  final Map<String, dynamic> values;

  /// [values] carried in from a bookmark or the previous chapter override the
  /// script's defaults.
  /// False until the reader has passed the title card of [sceneId]; a scene
  /// opened past its first step counts as seen.
  bool titleSeen;

  StoryState({
    required this.script,
    required this.sceneId,
    this.stepIndex = 0,
    Map<String, dynamic>? values,
  }) : values = {...script.variables, ...?values},
       titleSeen = stepIndex > 0;

  num number(String key) => switch (values[key]) {
    final num n => n,
    final Object? other => num.tryParse('${other ?? ''}') ?? 0,
  };

  void set(String key, Object? value) {
    final stat = script.stats[key];
    values[key] = stat != null && value is num
        ? value.clamp(stat.min, stat.max)
        : value;
  }

  final _notes = <String>[];

  /// Applies [effect]. Its toast, or else the stats it moved ("Belief +4"),
  /// is kept as a note for the reader to show; see [takeNotes].
  void apply(StoryEffect? effect) {
    if (effect == null) return;
    final changes = <StatChange>[];
    effect.add.forEach((key, delta) {
      final before = number(key);
      set(key, before + delta);
      final stat = script.stats[key];
      final moved = number(key) - before;
      if (stat != null && moved != 0) changes.add(StatChange(stat, moved));
    });
    effect.set.forEach(set);

    final toast = effect.toast;
    if (toast != null) {
      _notes.add(toast);
    } else if (changes.isNotEmpty) {
      _notes.add(changes.join(' · '));
    }
  }

  /// The notes collected since the last call.
  List<String> takeNotes() {
    final notes = List.of(_notes);
    _notes.clear();
    return notes;
  }

  StorySnapshot snapshot() => StorySnapshot(sceneId, stepIndex, {...values});

  void restore(StorySnapshot snapshot) {
    sceneId = snapshot.sceneId;
    stepIndex = snapshot.stepIndex;
    titleSeen = snapshot.stepIndex > 0;
    values
      ..clear()
      ..addAll(snapshot.values);
  }
}

class StorySnapshot {
  final String sceneId;
  final int stepIndex;
  final Map<String, dynamic> values;

  const StorySnapshot(this.sceneId, this.stepIndex, this.values);
}

class StatChange {
  final StoryStat stat;
  final num delta;

  const StatChange(this.stat, this.delta);

  @override
  String toString() {
    final amount = delta % 1 == 0 ? delta.toInt() : delta;
    return '${stat.label} ${delta > 0 ? '+' : ''}$amount';
  }
}

/// The beat the engine parked on.
sealed class StoryStop {
  const StoryStop();
}

final class LineStop extends StoryStop {
  final LineStep step;

  const LineStop(this.step);
}

final class ChoiceStop extends StoryStop {
  final ChoiceStep step;

  const ChoiceStop(this.step);
}

/// The flow entered a scene that opens a new part of the chapter; the
/// reader shows its title card before the scene's first beat.
final class TitleStop extends StoryStop {
  final String title;
  final String? label;

  const TitleStop(this.title, this.label);
}

/// The chapter is over: an `end` step was reached ([endingId] set), the
/// last scene ran out of steps, or the flow left for [nextScene], a scene
/// this chapter doesn't contain (the next chapter may start there).
final class ChapterEndStop extends StoryStop {
  final String endingId;
  final String title;
  final String? nextScene;

  const ChapterEndStop({this.endingId = '', this.title = '', this.nextScene});
}

/// Walks a [ChapterScript] step by step.
class StoryEngine {
  /// Gotos and branches that move without showing anything; past this the
  /// flow is assumed to loop forever and the chapter ends.
  static const _maxSilentMoves = 10000;

  final StoryState state;

  StoryEngine(this.state);

  ChapterScript get script => state.script;

  StoryScene? get scene => script.scenes[state.sceneId];

  /// Runs silent steps (effects, gotos, branches, skipped conditions) until
  /// the flow reaches something the reader sees.
  ///
  /// A shown line's effect is applied by [pass], when the reader moves on,
  /// so a bookmark saved on a line never applies it twice.
  StoryStop next() {
    for (var moves = 0; moves < _maxSilentMoves; moves++) {
      final scene = this.scene;
      if (scene == null) return ChapterEndStop(nextScene: state.sceneId);
      if (state.stepIndex >= scene.steps.length) return const ChapterEndStop();
      if (scene.title case final title? when state.stepIndex == 0 && !state.titleSeen) {
        return TitleStop(title, scene.titleLabel);
      }

      final step = scene.steps[state.stepIndex];
      if (!step.runsWith(state.values)) {
        state.stepIndex++;
        continue;
      }

      switch (step) {
        case LineStep():
          return LineStop(step);
        case ChoiceStep():
          return ChoiceStop(step);
        case EndStep():
          state.apply(step.effect);
          return ChapterEndStop(endingId: step.endingId, title: step.title);
        case EffectsStep():
          state.apply(step.effect);
          state.stepIndex++;
        case GotoStep():
          state.apply(step.effect);
          _moveTo(step.scene);
        case BranchStep():
          state.apply(step.effect);
          final target = step.resolve(state.values);
          // No case held and no else: carry on with the scene's next step.
          target == null ? state.stepIndex++ : _moveTo(target);
      }
    }
    return const ChapterEndStop();
  }

  /// The reader tapped past [stop]: its effect fires and the flow moves on.
  void pass(LineStop stop) {
    state.apply(stop.step.effect);
    state.stepIndex++;
  }

  /// The title card was shown; the scene's first beat comes next.
  void passTitle() => state.titleSeen = true;

  bool isAvailable(StoryChoice choice) =>
      choice.requires.every((condition) => condition.holds(state.values));

  /// Applies [choice] and moves to its scene; false when it is locked.
  bool choose(StoryChoice choice) {
    if (!isAvailable(choice)) return false;
    state.apply(choice.effect);
    _moveTo(choice.next);
    return true;
  }

  void _moveTo(String sceneId) {
    state.sceneId = sceneId;
    state.stepIndex = 0;
    state.titleSeen = false;
  }
}
