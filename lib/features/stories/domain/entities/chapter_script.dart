import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

/// One playable chapter: its scenes, the variables they read and write, and
/// where its art lives.
class ChapterScript {
  final String storyId;

  /// 1-based chapter number.
  final int number;
  final String title;
  final String startSceneId;

  /// Default values of every story variable and stat, by name.
  final Map<String, dynamic> variables;
  final Map<String, StoryStat> stats;
  final Map<String, StoryCharacter> characters;
  final Map<String, StoryScene> scenes;
  final AssetCatalog assets;

  /// Background key → what moves in that picture (lamps, rain, mist...).
  final Map<String, LivingScenery> living;

  /// Background used by scenes that don't set their own.
  final String? background;

  /// Ambience used by scenes that don't set their own.
  final String? ambience;

  /// The main character: thoughts are their inner voice, so their sprite
  /// shows with them. Null when the document doesn't name one.
  final String? protagonist;

  /// What the parser had to guess or skip; empty for a clean document.
  final List<String> warnings;

  const ChapterScript({
    required this.storyId,
    required this.number,
    required this.title,
    required this.startSceneId,
    this.variables = const {},
    this.stats = const {},
    this.characters = const {},
    required this.scenes,
    this.assets = const AssetCatalog(),
    this.living = const {},
    this.background,
    this.ambience,
    this.protagonist,
    this.warnings = const [],
  });

  String? backgroundOf(StoryScene scene, [LineStep? step]) =>
      step?.background ?? scene.background ?? background;

  String? ambienceOf(StoryScene scene, [LineStep? step]) =>
      step?.ambience ?? scene.ambience ?? ambience;

  /// Display name of a speaker id; ids without a character entry are shown
  /// as written.
  String speakerName(String speaker) => characters[speaker]?.name ?? speaker;

  /// Who is drawn for [step]: the speaker of a line of dialogue, the
  /// [protagonist] for a thought, nobody for narration.
  String? figureOf(LineStep step) => switch (step.kind) {
    LineKind.dialogue => step.speaker,
    LineKind.thought => protagonist,
    LineKind.narration => null,
  };

  /// The scenes [sceneId] can lead to: its gotos, choices and branches.
  List<String> nextScenes(String sceneId) => [
    for (final step in scenes[sceneId]?.steps ?? const <StoryStep>[])
      ...switch (step) {
        GotoStep(:final scene) => [scene],
        ChoiceStep(:final options) => [for (final option in options) option.next],
        BranchStep(:final cases, :final elseScene) => [
          for (final test in cases) test.scene,
          ?elseScene,
        ],
        _ => const <String>[],
      },
  ];

  /// The scenes in the order a reader starting at [from] (the start scene by
  /// default) can reach them, nearest first, each with its distance in
  /// scene changes; scenes that can't be reached from there come last.
  List<(String, int)> scenesByDistance({String? from}) {
    final start = from != null && scenes.containsKey(from) ? from : startSceneId;
    final distance = <String, int>{start: 0};
    final order = <String>[start];
    for (var i = 0; i < order.length; i++) {
      for (final next in nextScenes(order[i])) {
        if (scenes.containsKey(next) && !distance.containsKey(next)) {
          distance[next] = distance[order[i]]! + 1;
          order.add(next);
        }
      }
    }
    return [
      for (final id in order) (id, distance[id]!),
      for (final id in scenes.keys)
        if (!distance.containsKey(id)) (id, 1 << 20),
    ];
  }

  /// Every image the chapter can show, without duplicates, in the order a
  /// reader starting at [from] meets them: scene and step backgrounds plus
  /// the sprite of every figure (per expression when the document declares
  /// expression sprites). Characters in [dressed] are left out: their
  /// sprites come from the story's wardrobe instead.
  List<StoryAsset> requiredAssets({Set<String> dressed = const {}, String? from}) {
    final plan = assetPlan(dressed: dressed, from: from, openingScenes: 0);
    return [...plan.opening, ...plan.rest];
  }

  /// [requiredAssets] split in two: what the scenes up to [openingScenes]
  /// scene changes away from [from] show (needed before the reader opens),
  /// and the rest (fetched while the reader reads).
  ({List<StoryAsset> opening, List<StoryAsset> rest}) assetPlan({
    Set<String> dressed = const {},
    String? from,
    int openingScenes = 1,
  }) {
    final opening = <String, StoryAsset>{};
    final rest = <String, StoryAsset>{};

    void add(StoryAsset? asset, bool early) {
      if (asset == null) return;
      final id = asset.remotePath ?? asset.bundledPath;
      if (id == null || opening.containsKey(id) || rest.containsKey(id)) return;
      (early ? opening : rest)[id] = asset;
    }

    add(assets.background(background), true);
    for (final (id, distance) in scenesByDistance(from: from)) {
      final scene = scenes[id]!;
      final early = distance <= openingScenes;
      add(assets.background(scene.background), early);
      for (final step in scene.steps) {
        if (step is LineStep) {
          add(assets.background(step.background), early);
          final figure = figureOf(step);
          if (!dressed.contains(figure)) add(assets.sprite(figure, step.expression), early);
        }
      }
    }
    return (opening: opening.values.toList(), rest: rest.values.toList());
  }
}

class StoryScene {
  final String id;
  final String? background;
  final String? music;

  /// Particle mood drawn over the background: `dust`, `dream`, `embers`,
  /// `fireflies` or `none`.
  final String? ambience;

  /// Title of the part of the chapter this scene opens ("The Stone"), shown
  /// as a title card when the flow enters the scene; null for most scenes.
  final String? title;

  /// Small label above [title] ("Knot Two").
  final String? titleLabel;
  final List<StoryStep> steps;

  const StoryScene({
    required this.id,
    this.background,
    this.music,
    this.ambience,
    this.title,
    this.titleLabel,
    required this.steps,
  });
}

/// A number the reader moves with their choices, clamped to [min]..[max].
class StoryStat {
  final String key;
  final String label;
  final num min;
  final num max;
  final num start;
  final String? color;

  const StoryStat({
    required this.key,
    required this.label,
    this.min = 0,
    this.max = 100,
    this.start = 0,
    this.color,
  });
}

class StoryCharacter {
  final String id;
  final String name;
  final String role;
  final List<String> expressions;

  /// False for characters that must never be drawn.
  final bool visible;

  const StoryCharacter({
    required this.id,
    required this.name,
    this.role = '',
    this.expressions = const [],
    this.visible = true,
  });
}

// ---------------------------------------------------------------------------
// Steps
// ---------------------------------------------------------------------------

/// One beat of a scene. Any step may carry [conditions] (all must hold or the
/// step is skipped) and an [effect] (applied when the step is passed).
sealed class StoryStep {
  final List<StoryCondition> conditions;
  final StoryEffect? effect;

  const StoryStep({this.conditions = const [], this.effect});

  bool runsWith(Map<String, dynamic> values) =>
      conditions.every((condition) => condition.holds(values));
}

enum LineKind { narration, dialogue, thought }

/// Text the reader taps through: narration, a character's line, or the
/// protagonist's inner voice.
final class LineStep extends StoryStep {
  final LineKind kind;
  final String text;
  final String? speaker;
  final String? expression;

  /// Inner-voice mood of a thought (`skeptic`, `faith`, ...).
  final String? tone;

  /// Citation shown under the text, e.g. `Quran 28:7`.
  final String? source;

  /// Overrides the scene background for this beat.
  final String? background;

  /// Overrides the scene ambience for this beat.
  final String? ambience;

  const LineStep({
    required this.kind,
    required this.text,
    this.speaker,
    this.expression,
    this.tone,
    this.source,
    this.background,
    this.ambience,
    super.conditions,
    super.effect,
  });
}

/// A question with options; waits for the reader.
final class ChoiceStep extends StoryStep {
  final String prompt;
  final List<StoryChoice> options;

  const ChoiceStep({
    required this.prompt,
    required this.options,
    super.conditions,
    super.effect,
  });
}

/// Changes variables without showing anything.
final class EffectsStep extends StoryStep {
  const EffectsStep({super.conditions, required StoryEffect super.effect});
}

/// Picks the next scene: the first case whose conditions hold, else [elseScene].
final class BranchStep extends StoryStep {
  final List<StoryBranchCase> cases;
  final String? elseScene;

  const BranchStep({
    required this.cases,
    this.elseScene,
    super.conditions,
    super.effect,
  });

  String? resolve(Map<String, dynamic> values) {
    for (final test in cases) {
      if (test.conditions.every((c) => c.holds(values))) return test.scene;
    }
    return elseScene;
  }
}

final class GotoStep extends StoryStep {
  final String scene;

  const GotoStep({required this.scene, super.conditions, super.effect});
}

/// Ends the chapter, optionally naming the ending reached.
final class EndStep extends StoryStep {
  final String endingId;
  final String title;

  const EndStep({
    this.endingId = '',
    this.title = '',
    super.conditions,
    super.effect,
  });
}

class StoryChoice {
  final String text;

  /// Scene the option leads to.
  final String next;

  /// All must hold for the option to be pickable; otherwise it shows greyed
  /// out with [lockHint].
  final List<StoryCondition> requires;
  final String? lockHint;
  final StoryEffect? effect;

  const StoryChoice({
    required this.text,
    required this.next,
    this.requires = const [],
    this.lockHint,
    this.effect,
  });
}

class StoryBranchCase {
  final List<StoryCondition> conditions;
  final String scene;

  const StoryBranchCase({required this.conditions, required this.scene});
}

enum ConditionOp { equal, notEqual, greater, greaterOrEqual, less, lessOrEqual }

/// `variable op value`, e.g. `belief >= 50`.
class StoryCondition {
  final String variable;
  final ConditionOp op;
  final Object? value;

  const StoryCondition({
    required this.variable,
    this.op = ConditionOp.equal,
    this.value,
  });

  bool holds(Map<String, dynamic> values) {
    final actual = values[variable];
    return switch (op) {
      ConditionOp.equal => _equal(actual, value),
      ConditionOp.notEqual => !_equal(actual, value),
      ConditionOp.greater => _compare(actual, value) > 0,
      ConditionOp.greaterOrEqual => _compare(actual, value) >= 0,
      ConditionOp.less => _compare(actual, value) < 0,
      ConditionOp.lessOrEqual => _compare(actual, value) <= 0,
    };
  }

  static bool _equal(Object? a, Object? b) =>
      a is num && b is num ? a == b : '${a ?? ''}' == '${b ?? ''}';

  /// Numbers compare as numbers (a missing variable counts as 0), anything
  /// else as text.
  static int _compare(Object? a, Object? b) {
    if ((a is num || a == null) && b is num) return (a as num? ?? 0).compareTo(b);
    return '${a ?? ''}'.compareTo('${b ?? ''}');
  }
}

/// Variable changes: [add] adds to numbers, [set] overwrites; [toast] is a
/// short note the reader shows when the effect fires.
class StoryEffect {
  final Map<String, num> add;
  final Map<String, Object?> set;
  final String? toast;

  const StoryEffect({this.add = const {}, this.set = const {}, this.toast});

  bool get isEmpty => add.isEmpty && set.isEmpty && toast == null;
}
