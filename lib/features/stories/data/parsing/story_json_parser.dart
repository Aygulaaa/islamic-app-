import 'dart:convert';

import 'package:islamic_app/features/stories/data/parsing/json_fields.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

/// Turns a chapter document into a [ChapterScript], accepting the shapes
/// stories are usually written in rather than one exact schema:
///
/// - a chapter document: `{ meta, variables, stats, characters, assets, scenes }`;
/// - a whole story: `{ chapters: [ ... ] }`, or `scenes` tagged with a
///   `chapter` number; the requested chapter is picked out;
/// - a flat script: `{ steps: [...] }` or just a list of lines.
///
/// Scenes may be a map keyed by id or a list with ids. Steps may name their
/// type (with common synonyms) or leave it to be inferred from their fields.
/// Anything unusable is skipped and reported in [ChapterScript.warnings];
/// only a document without a single scene is rejected ([FormatException]).
///
/// The full format is described in `docs/STORY_JSON_FORMAT.md`.
class StoryJsonParser {
  const StoryJsonParser();

  ChapterScript parseChapter(
    Object? source, {
    required String storyId,
    required int number,
    String? title,
  }) => _ChapterParse(storyId, number, title).run(_decode(source));

  static Object? _decode(Object? source) {
    if (source is! String) return source;
    try {
      return jsonDecode(source);
    } on FormatException catch (e) {
      throw FormatException('The chapter is not valid JSON: ${e.message}');
    }
  }
}

// Field names, most common first.
const _sceneLists = ['scenes', 'nodes', 'passages', 'pages'];
const _stepLists = [
  'steps', 'lines', 'beats', 'script', 'dialogue', 'dialogues', 'events',
  'content', 'flow', 'sequence',
];
const _textKeys = ['text', 'body', 'line', 'content', 'message', 'say'];
const _speakerKeys = ['speaker', 'character', 'who', 'actor', 'by', 'from', 'name'];
const _targetKeys = ['next', 'goto', 'go_to', 'scene', 'target', 'to', 'leads_to', 'jump'];
const _conditionKeys = ['if', 'when', 'requires', 'require', 'conditions', 'condition'];
const _backgroundKeys = ['background', 'bg', 'backdrop', 'image', 'location'];
const _ambienceKeys = ['ambience', 'ambiance', 'particles', 'atmosphere', 'fx', 'weather'];
const _spriteKeys = ['sprite', 'image', 'portrait', 'avatar'];

const _typeAliases = {
  'narration': ['narration', 'narrate', 'narrator', 'description', 'describe', 'caption', 'story', 'text'],
  'dialogue': ['dialogue', 'dialog', 'say', 'says', 'speech', 'speak', 'talk', 'line', 'chat', 'message'],
  'thought': ['thought', 'think', 'thinking', 'monologue', 'inner', 'innervoice', 'reflection'],
  'effects': ['effects', 'effect', 'set', 'add', 'increase', 'vars', 'variables', 'update', 'stats', 'change'],
  'choice': ['choice', 'choices', 'menu', 'options', 'question', 'decision', 'prompt', 'ask'],
  'branch': ['branch', 'if', 'switch', 'condition', 'conditional', 'cond', 'check'],
  'goto': ['goto', 'go', 'jump', 'next', 'scene', 'redirect', 'continue'],
  'end': ['end', 'ending', 'finish', 'stop', 'chapterend', 'exit', 'done'],
};

class _ChapterParse {
  final String storyId;
  final int number;
  final String? title;
  final warnings = <String>[];

  /// `chapter_title` of the first scene of this chapter.
  String? _sceneChapterTitle;

  /// True when the scenes were picked out of a whole-story file by their
  /// `chapter` tag; its `meta.title` is then the story's, not the chapter's.
  bool _fromWholeStory = false;

  _ChapterParse(this.storyId, this.number, this.title);

  /// True when the document says which chapter it is (`meta.chapter` or
  /// `meta.episode`); a `chapter` tag on its scenes then numbers the parts
  /// inside it rather than picking scenes out of a whole story.
  bool _singleChapter = false;

  ChapterScript run(Object? document) {
    final chapter = _selectChapter(document);
    final root = JsonFields(chapter.document);
    final meta = _meta(root, chapter.parent);
    _singleChapter = chapter.parent == null &&
        JsonFields(root.raw(['meta', 'info', 'header'])).integer(['chapter', 'episode']) != null;

    final characters = _characters(chapter.merged(['characters', 'cast', 'people']));
    final stats = _stats(chapter.merged(['stats']));
    final variables = <String, dynamic>{
      for (final stat in stats.values) stat.key: stat.start,
      ...chapter.merged(['variables', 'vars', 'state', 'flags']),
    };

    final scenes = _scenes(chapter.document, root);
    if (scenes.isEmpty) {
      throw const FormatException('The chapter has no scenes or lines to show.');
    }

    var start = meta.string(['start_scene', 'start', 'entry', 'first_scene', 'start_scene_id']);
    if (start == null || !scenes.containsKey(start)) {
      if (start != null) warnings.add('start scene "$start" not found; using the first scene');
      start = scenes.keys.first;
    }

    _checkTargets(scenes);

    return ChapterScript(
      storyId: storyId,
      number: number,
      title: title ??
          (_fromWholeStory ? _sceneChapterTitle : null) ??
          meta.string(['chapter_title', 'episode_title', 'title', 'name']) ??
          _sceneChapterTitle ??
          'Chapter $number',
      startSceneId: start,
      variables: variables,
      stats: stats,
      characters: characters,
      scenes: scenes,
      assets: _assets(chapter, characters),
      living: _living(chapter),
      background: meta.string(_backgroundKeys),
      ambience: meta.string(_ambienceKeys),
      protagonist: meta.string(['protagonist', 'main_character', 'player', 'hero']),
      warnings: List.unmodifiable(warnings),
    );
  }

  // -------------------------------------------------------------------------
  // Document shape
  // -------------------------------------------------------------------------

  _SelectedChapter _selectChapter(Object? document) {
    final root = JsonFields(document);
    final chapters = root.raw(['chapters', 'parts', 'episodes']);
    if (chapters == null) return _SelectedChapter(document, null);

    final list = chapters is Map
        ? [
            for (final entry in chapters.entries)
              {'number': entry.key, ...JsonFields.asMap(entry.value)},
          ]
        : JsonFields.asList(chapters);

    for (final (index, item) in list.indexed) {
      final fields = JsonFields(item);
      final n = fields.integer(['number', 'chapter', 'index', 'no', 'id']) ?? index + 1;
      if (n != number) continue;

      // A chapter list that only holds titles, with the scenes at the top
      // level: read the top level with this chapter's fields as its meta.
      if (fields.raw(_sceneLists) == null && fields.raw(_stepLists) == null) {
        return _SelectedChapter({
          ...JsonFields.asMap(document),
          'meta': {...JsonFields.asMap(root.raw(['meta'])), ...JsonFields.asMap(item)},
        }, null);
      }
      return _SelectedChapter(item, document);
    }
    throw FormatException('The story has no chapter $number.');
  }

  JsonFields _meta(JsonFields root, Object? parent) {
    final fields = <String, Object?>{
      ...JsonFields.asMap(JsonFields(parent).raw(['meta', 'info', 'story'])),
      ...JsonFields.asMap(root.raw(['meta', 'info', 'header'])),
    };
    // Plain chapter fields (title, start_scene...) may sit at the top level.
    for (final key in ['title', 'name', 'start_scene', 'start', 'background', 'bg', 'ambience']) {
      if (root.has([key]) && !JsonFields(fields).has([key])) {
        fields[key] = root.raw([key]);
      }
    }
    return JsonFields(fields);
  }

  // -------------------------------------------------------------------------
  // Characters, stats, assets
  // -------------------------------------------------------------------------

  Map<String, StoryCharacter> _characters(Map<String, Object?> raw) {
    final result = <String, StoryCharacter>{};
    raw.forEach((id, value) {
      if (value is String) {
        result[id] = StoryCharacter(id: id, name: value);
        return;
      }
      final fields = JsonFields(value);
      final sprite = fields.raw(_spriteKeys);
      // `"sprite": null`, `false` or `"none"` mean "never draw this one".
      final noSprite = fields.has(_spriteKeys) &&
          (sprite == null ||
              JsonFields.asBool(sprite) == false ||
              JsonFields.asString(sprite)?.toLowerCase() == 'none');
      final hidden = noSprite ||
          fields.boolean(['hidden']) == true ||
          fields.boolean(['show', 'visible', 'show_sprite']) == false;

      result[id] = StoryCharacter(
        id: id,
        name: fields.string(['name', 'display_name', 'title']) ?? id,
        role: fields.string(['role', 'description', 'bio']) ?? '',
        expressions: [
          for (final e in fields.list(['expressions', 'emotions', 'moods']))
            ?JsonFields.asString(e),
          ...fields.entries(['sprites']).keys,
        ],
        visible: !hidden,
      );
    });
    return result;
  }

  Map<String, StoryStat> _stats(Map<String, Object?> raw) => {
    for (final MapEntry(:key, :value) in raw.entries)
      key: StoryStat(
        key: key,
        label: JsonFields(value).string(['label', 'name', 'title']) ?? key,
        min: JsonFields(value).number(['min', 'minimum']) ?? 0,
        max: JsonFields(value).number(['max', 'maximum']) ?? 100,
        start: JsonFields(value).number(['start', 'initial', 'default', 'value']) ??
            JsonFields.asNumber(value) ??
            0,
        color: JsonFields(value).string(['color', 'colour']),
      ),
  };

  AssetCatalog _assets(_SelectedChapter chapter, Map<String, StoryCharacter> characters) {
    final block = JsonFields(chapter.merged(['assets', 'media', 'files']));
    final base = (block.string(['base', 'root', 'prefix', 'folder', 'path']) ?? '')
        .replaceAll(RegExp(r'^/+|/+$'), '');

    // Backgrounds: a map `{ key: path }` or a list of `{ key, path }`. A plain
    // list of keys only names them; their files follow the convention.
    final backgrounds = <String, StoryAsset>{};
    void addBackgrounds(Object? raw) {
      final entries = raw is List
          ? {
              for (final item in raw)
                ?JsonFields(item).string(['key', 'id', 'name']): item,
            }
          : JsonFields.asMap(raw);
      entries.forEach((key, value) {
        final asset = _asset(StoryAssetKind.background, key, value, base);
        if (asset != null) backgrounds[key] = asset;
      });
    }

    chapter.rawBlocks(['backgrounds']).forEach(addBackgrounds);
    addBackgrounds(block.raw(['backgrounds', 'background', 'bg']));

    // Sprites: from the assets block, then from each character's own fields.
    final sprites = <String, Map<String, StoryAsset>>{};
    void addSprite(String id, String expression, Object? value) {
      final key = expression.isEmpty ? id : '$id:$expression';
      final asset = _asset(StoryAssetKind.character, key, value, base);
      if (asset != null) (sprites[id] ??= {})[expression] = asset;
    }

    void addSprites(String id, Object? raw) {
      if (raw is String || JsonFields(raw).raw(['path', 'file', 'url', 'src', 'fallback']) != null) {
        addSprite(id, '', raw);
        return;
      }
      JsonFields.asMap(raw).forEach((expression, value) {
        final normalized = JsonFields.normalizeKey(expression);
        if (normalized == 'expressions') {
          addSprites(id, value);
          return;
        }
        final isDefault = const ['default', 'sprite', 'base', ''].contains(normalized);
        addSprite(id, isDefault ? '' : expression, value);
      });
    }

    block.entries(['characters', 'sprites', 'cast']).forEach(addSprites);
    final rawCharacters = chapter.merged(['characters', 'cast', 'people']);
    for (final character in characters.values.where((c) => c.visible)) {
      final fields = JsonFields(rawCharacters[character.id]);
      final sprite = fields.raw(_spriteKeys);
      if (sprite is String || sprite is Map) addSprites(character.id, sprite);
      final perExpression = fields.raw(['sprites']);
      if (perExpression is Map) addSprites(character.id, perExpression);
    }

    return AssetCatalog(
      base: base,
      backgrounds: backgrounds,
      sprites: sprites,
      hiddenCharacters: {
        for (final c in characters.values)
          if (!c.visible) c.id,
      },
    );
  }

  /// `assets.living`: background key → `{ "size": [w, h], "layers": [...] }`
  /// (or just the list of layers). Layers of an unknown type are skipped.
  Map<String, LivingScenery> _living(_SelectedChapter chapter) {
    final block = JsonFields(chapter.merged(['assets', 'media', 'files']));
    final living = <String, LivingScenery>{};
    JsonFields.asMap(block.raw(['living', 'scenery', 'animations'])).forEach((key, value) {
      final fields = JsonFields(value);
      final size = fields.list(['size', 'dimensions']).map(JsonFields.asNumber).toList();
      final layers = <LivingLayer>[
        for (final raw in value is List ? value : fields.list(['layers', 'effects']))
          ?_livingLayer(key, raw),
      ];
      if (layers.isEmpty) return;
      living[key] = LivingScenery(
        width: (size.firstOrNull ?? 9).toDouble(),
        height: (size.length > 1 ? size[1] ?? 16 : 16).toDouble(),
        layers: layers,
      );
    });
    return living;
  }

  LivingLayer? _livingLayer(String background, Object? raw) {
    final fields = JsonFields(raw);
    final kind = LivingKind.from(fields.string(['type', 'kind', 'effect']));
    if (kind == null) {
      warnings.add('living layer of "$background" has an unknown type; skipped');
      return null;
    }
    double? number(List<String> names) => fields.number(names)?.toDouble();
    final area = fields.list(['area', 'rect', 'region']).map(JsonFields.asNumber).toList();
    const layer = LivingLayer(kind: LivingKind.glow);
    return LivingLayer(
      kind: kind,
      x: number(['x', 'left']) ?? layer.x,
      y: number(['y', 'top']) ?? layer.y,
      radius: number(['radius', 'size', 'r']) ?? layer.radius,
      height: number(['height', 'thickness']) ?? layer.height,
      angle: number(['angle', 'direction']) ?? layer.angle,
      spread: number(['spread', 'width']) ?? layer.spread,
      length: number(['length', 'reach']) ?? layer.length,
      strength: (number(['strength', 'intensity', 'opacity']) ?? layer.strength).clamp(0, 1),
      speed: number(['speed']) ?? layer.speed,
      color: _color(fields.string(['color', 'colour', 'tint'])) ?? layer.color,
      flicker: Flicker.from(fields.string(['flicker', 'motion', 'style'])),
      area: area.length == 4 && area.every((v) => v != null)
          ? [for (final v in area) v!.toDouble()]
          : null,
    );
  }

  /// `#RRGGBB` or `#AARRGGBB`.
  static int? _color(String? hex) {
    final digits = hex?.replaceFirst('#', '');
    if (digits == null || (digits.length != 6 && digits.length != 8)) return null;
    final value = int.tryParse(digits, radix: 16);
    if (value == null) return null;
    return digits.length == 6 ? 0xFF000000 | value : value;
  }

  /// One asset declaration: a bucket path (relative to [base]), a bundled
  /// `assets/...` path, an absolute URL, or `{ "path": ..., "fallback": ... }`.
  StoryAsset? _asset(StoryAssetKind kind, String key, Object? value, String base) {
    String? remote;
    String? bundled;

    void take(String? path) {
      if (path == null) return;
      if (path.startsWith('asset:')) {
        bundled ??= path.substring('asset:'.length);
      } else if (path.startsWith('assets/')) {
        bundled ??= path;
      } else if (path.startsWith('http://') || path.startsWith('https://')) {
        remote ??= path;
      } else {
        final clean = path.replaceFirst(RegExp(r'^/+'), '');
        remote ??= base.isEmpty || path.startsWith('/') ? clean : '$base/$clean';
      }
    }

    if (value is String) {
      take(value);
    } else {
      final fields = JsonFields(value);
      take(fields.string(['path', 'file', 'url', 'src', 'remote']));
      take(fields.string(['fallback', 'bundled', 'local', 'asset']));
    }
    if (remote == null && bundled == null) return null;
    return StoryAsset(kind: kind, key: key, remotePath: remote, bundledPath: bundled);
  }

  // -------------------------------------------------------------------------
  // Scenes
  // -------------------------------------------------------------------------

  Map<String, StoryScene> _scenes(Object? document, JsonFields root) {
    // A bare list of lines, or an object holding one: a single scene.
    if (document is List) {
      final looksLikeScenes = document.isNotEmpty &&
          document.every((item) => JsonFields(item).raw(_stepLists) is List);
      return looksLikeScenes
          ? _scenesFrom(JsonFields({'scenes': document}))
          : {'start': _scene('start', {'steps': document})};
    }
    if (root.raw(_sceneLists) == null && root.raw(_stepLists) is List) {
      return {'start': _scene('start', document)};
    }
    return _scenesFrom(root);
  }

  Map<String, StoryScene> _scenesFrom(JsonFields root) {
    final raw = root.raw(_sceneLists);
    final entries = <MapEntry<String, Object?>>[
      if (raw is Map)
        for (final entry in raw.entries) MapEntry('${entry.key}', entry.value)
      else
        for (final (index, item) in JsonFields.asList(raw).indexed)
          MapEntry(
            JsonFields(item).string(['id', 'key', 'name', 'scene_id']) ?? 'scene_${index + 1}',
            item,
          ),
    ];

    // A whole-story file whose scenes carry their chapter number: keep this
    // chapter's scenes (or all of them when none is tagged with it).
    final tagged = _singleChapter
        ? const <MapEntry<String, Object?>>[]
        : entries
            .where((e) => JsonFields(e.value).integer(['chapter', 'chapter_number']) == number)
            .toList();
    final chosen = tagged.isNotEmpty ? tagged : entries;
    _fromWholeStory = tagged.isNotEmpty && tagged.length < entries.length;

    _sceneChapterTitle = chosen.isEmpty
        ? null
        : JsonFields(chosen.first.value).string(['chapter_title']);

    return {
      for (final entry in chosen) entry.key: _scene(entry.key, entry.value),
    };
  }

  StoryScene _scene(String id, Object? raw) {
    final fields = JsonFields(raw);
    final where = 'scene "$id"';
    final steps = <StoryStep>[];

    final rawSteps = fields.list(_stepLists);
    for (final (index, rawStep) in rawSteps.indexed) {
      final step = _step(rawStep, '$where, step ${index + 1}');
      if (step != null) steps.add(step);
    }

    // Row-style scenes: one text, then `choices` or `next` on the scene.
    if (rawSteps.isEmpty && fields.string(_textKeys) != null) {
      final line = _line(fields, null, where);
      if (line != null) steps.add(line);
    }
    final sceneChoices = fields.list(['choices', 'options', 'answers']);
    if (sceneChoices.isNotEmpty && steps.whereType<ChoiceStep>().isEmpty) {
      steps.add(ChoiceStep(
        prompt: fields.string(['prompt', 'question']) ?? '',
        options: _options(sceneChoices, where),
      ));
    }
    final next = fields.string(['next', 'goto', 'go_to', 'leads_to']);
    if (next != null && (steps.isEmpty || steps.last is! GotoStep)) {
      steps.add(GotoStep(scene: next));
    }

    if (steps.isEmpty) warnings.add('$where has nothing to show');

    return StoryScene(
      id: id,
      background: fields.string(_backgroundKeys),
      music: fields.string(['music', 'bgm', 'soundtrack', 'audio']),
      ambience: fields.string(_ambienceKeys),
      title: fields.string(['title', 'part_title', 'chapter_title']),
      titleLabel: fields.string(['title_label', 'part_label']),
      steps: steps,
    );
  }

  // -------------------------------------------------------------------------
  // Steps
  // -------------------------------------------------------------------------

  static String? _canonicalType(String? raw) {
    if (raw == null) return null;
    final key = JsonFields.normalizeKey(raw);
    for (final MapEntry(key: type, value: aliases) in _typeAliases.entries) {
      if (aliases.contains(key)) return type;
    }
    return null;
  }

  StoryStep? _step(Object? raw, String where) {
    if (raw is String) {
      final text = raw.trim();
      return text.isEmpty ? null : LineStep(kind: LineKind.narration, text: text);
    }
    if (raw is! Map) {
      warnings.add('$where is not an object; skipped');
      return null;
    }

    final fields = JsonFields(raw);
    final declared = fields.string(['type', 'kind', 't', 'action', 'step']);
    final type = _canonicalType(declared) ?? _inferType(fields);
    if (declared != null && _canonicalType(declared) == null) {
      warnings.add('$where: unknown type "$declared", read as ${type ?? 'nothing'}');
    }

    final conditions = _conditions(fields.raw(_conditionKeys));
    final effect = _effect(fields, declared);

    switch (type) {
      case 'narration' || 'dialogue' || 'thought':
        return _line(fields, type, where, conditions: conditions, effect: effect);

      case 'choice':
        return ChoiceStep(
          prompt: fields.string(['prompt', 'question', 'text', 'title']) ?? '',
          options: _options(fields.list(['options', 'choices', 'answers', 'items']), where),
          conditions: conditions,
          effect: effect,
        );

      case 'branch':
        final cases = [
          for (final c in fields.list(['cases', 'branches', 'paths', 'options']))
            if (JsonFields(c).string(['goto', 'next', 'scene', 'then', 'target']) case final scene?)
              StoryBranchCase(conditions: _conditions(JsonFields(c).raw(_conditionKeys)), scene: scene),
        ];
        // `{ "if": [...], "goto": "x", "else": "y" }`: one condition with a
        // target instead of a case list; the `if` is then the case's test.
        final single = cases.isEmpty
            ? fields.string(['goto', 'next', 'then', 'scene', 'target'])
            : null;
        return BranchStep(
          cases: single == null
              ? cases
              : [StoryBranchCase(conditions: conditions, scene: single)],
          elseScene: _sceneOrContinue(fields.string(['else', 'default', 'otherwise', 'fallback'])),
          conditions: single == null ? conditions : const [],
          effect: effect,
        );

      case 'goto':
        final scene = fields.string(_targetKeys);
        if (scene == null) {
          warnings.add('$where: goto without a scene; skipped');
          return null;
        }
        return GotoStep(scene: scene, conditions: conditions, effect: effect);

      case 'end':
        return EndStep(
          endingId: fields.string(['ending_id', 'ending', 'id', 'result']) ?? '',
          title: fields.string(['title', 'name', 'label']) ?? '',
          conditions: conditions,
          effect: effect,
        );

      case 'effects':
        if (effect == null) {
          warnings.add('$where: effects without changes; skipped');
          return null;
        }
        return EffectsStep(conditions: conditions, effect: effect);

      default:
        warnings.add('$where: nothing to show or do; skipped');
        return null;
    }
  }

  /// `"else": "continue"` (or `"next"`) means carry on with the next step,
  /// the same as no else at all.
  static String? _sceneOrContinue(String? scene) =>
      const ['continue', 'next', 'none', ''].contains(scene?.trim().toLowerCase()) ? null : scene;

  String? _inferType(JsonFields fields) {
    if (fields.list(['options', 'choices', 'answers']).isNotEmpty) return 'choice';
    if (fields.has(['cases', 'branches'])) return 'branch';
    if (fields.has(['ending_id', 'ending'])) return 'end';
    if (fields.string(_textKeys) != null) {
      return _speakerId(fields.raw(_speakerKeys)) == null ? 'narration' : 'dialogue';
    }
    if (fields.string(_targetKeys) != null) return 'goto';
    if (_effect(fields, null) != null) return 'effects';
    return null;
  }

  LineStep? _line(
    JsonFields fields,
    String? type,
    String where, {
    List<StoryCondition> conditions = const [],
    StoryEffect? effect,
  }) {
    final text = fields.string(_textKeys);
    if (text == null) {
      warnings.add('$where: line without text; skipped');
      return null;
    }
    var speaker = _speakerId(fields.raw(_speakerKeys));
    if (speaker != null && JsonFields.normalizeKey(speaker) == 'narrator') speaker = null;

    return LineStep(
      kind: switch (type) {
        'thought' => LineKind.thought,
        'narration' => LineKind.narration,
        _ => speaker == null ? LineKind.narration : LineKind.dialogue,
      },
      text: text,
      speaker: speaker,
      expression: fields.string(['expression', 'emotion', 'mood', 'face', 'pose', 'expr']),
      tone: fields.string(['tone', 'voice', 'style']),
      source: fields.string(['source', 'ref', 'reference', 'citation', 'ayah', 'verse']),
      background: fields.string(['background', 'bg', 'backdrop']),
      ambience: fields.string(_ambienceKeys),
      conditions: conditions,
      effect: effect,
    );
  }

  /// A speaker written as an id, or as `{ "id": ..., "name": ... }`.
  String? _speakerId(Object? raw) {
    if (raw is Map) return JsonFields(raw).string(['id', 'key', 'name']);
    return JsonFields.asString(raw);
  }

  List<StoryChoice> _options(List<Object?> raw, String where) {
    final options = <StoryChoice>[];
    for (final (index, item) in raw.indexed) {
      if (item is String) {
        warnings.add('$where: option "${item.trim()}" has no target scene');
        options.add(StoryChoice(text: item.trim(), next: ''));
        continue;
      }
      final fields = JsonFields(item);
      final text = fields.string(['text', 'label', 'title', 'caption', 'option', 'answer']);
      if (text == null) {
        warnings.add('$where: option ${index + 1} has no text; skipped');
        continue;
      }
      final next = fields.string(_targetKeys);
      if (next == null) warnings.add('$where: option "$text" has no target scene');
      options.add(StoryChoice(
        text: text,
        next: next ?? '',
        requires: _conditions(fields.raw(_conditionKeys)),
        lockHint: fields.string(['lock_hint', 'locked_text', 'hint', 'lock_reason', 'locked']),
        effect: _effect(fields, null),
      ));
    }
    if (options.isEmpty) warnings.add('$where: choice without options');
    return options;
  }

  // -------------------------------------------------------------------------
  // Conditions and effects
  // -------------------------------------------------------------------------

  static const _conditionFieldKeys = {
    'var', 'variable', 'key', 'stat', 'flag', 'name', 'op', 'operator', 'cmp',
    'comparison', 'is', 'value', 'val', 'equals', 'to',
  };

  List<StoryCondition> _conditions(Object? raw) {
    final result = <StoryCondition>[];
    for (final item in JsonFields.asList(raw)) {
      if (item is String) {
        final parsed = _conditionFromText(item);
        if (parsed != null) result.add(parsed);
        continue;
      }
      final fields = JsonFields(item);
      final variable = fields.string(['var', 'variable', 'key', 'stat', 'flag', 'name']);
      if (variable != null) {
        result.add(StoryCondition(
          variable: variable,
          op: _op(fields.string(['op', 'operator', 'cmp', 'comparison', 'is'])),
          value: fields.raw(['value', 'val', 'equals', 'to']),
        ));
        continue;
      }
      // Shorthand: { "belief": { ">=": 50 }, "interpret": "log" }.
      JsonFields.asMap(item).forEach((key, value) {
        if (_conditionFieldKeys.contains(JsonFields.normalizeKey(key))) return;
        if (value is Map) {
          value.forEach((op, v) => result.add(
            StoryCondition(variable: key, op: _op('$op'), value: v),
          ));
        } else {
          result.add(StoryCondition(variable: key, value: value));
        }
      });
    }
    return result;
  }

  static final _conditionPattern =
      RegExp(r'^\s*([\w.]+)\s*(==|!=|>=|<=|=|>|<)\s*(.+?)\s*$');

  /// `"belief >= 50"`, `"interpret == 'log'"`, `"flag"` or `"!flag"`.
  StoryCondition? _conditionFromText(String text) {
    final match = _conditionPattern.firstMatch(text);
    if (match != null) {
      var value = match[3]!;
      if (RegExp(r'''^(['"]).*\1$''').hasMatch(value)) {
        value = value.substring(1, value.length - 1);
      }
      return StoryCondition(
        variable: match[1]!,
        op: _op(match[2]),
        value: num.tryParse(value) ?? value,
      );
    }
    final flag = text.trim();
    if (flag.isEmpty) return null;
    if (flag.startsWith('!')) {
      return StoryCondition(variable: flag.substring(1).trim(), value: 0);
    }
    return StoryCondition(variable: flag, op: ConditionOp.greater, value: 0);
  }

  static ConditionOp _op(String? raw) {
    final op = raw == null ? '==' : raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_]'), '');
    return switch (op) {
      '!=' || '<>' || 'ne' || 'neq' || 'not' || 'isnot' || 'notequal' => ConditionOp.notEqual,
      '>' || 'gt' || 'greater' || 'morethan' => ConditionOp.greater,
      '>=' || 'gte' || 'ge' || 'atleast' => ConditionOp.greaterOrEqual,
      '<' || 'lt' || 'less' || 'lessthan' => ConditionOp.less,
      '<=' || 'lte' || 'le' || 'atmost' => ConditionOp.lessOrEqual,
      _ => ConditionOp.equal,
    };
  }

  /// Changes written as `effect: {add, set, toast}`, a list of those,
  /// `add` / `set` / `toast` right on the step or option, or a one-variable
  /// step: `{ "type": "set" | "add", "var": "x", "value": 3 }`.
  StoryEffect? _effect(JsonFields fields, String? declaredType) {
    final add = <String, num>{};
    final set = <String, Object?>{};
    String? toast;

    void addAll(Object? raw, {bool negate = false}) {
      JsonFields.asMap(raw).forEach((key, value) {
        final amount = JsonFields.asNumber(value);
        if (amount == null) {
          warnings.add('"$key": "$value" is not a number; not added');
          return;
        }
        add[key] = (add[key] ?? 0) + (negate ? -amount : amount);
      });
    }

    void read(JsonFields source) {
      addAll(source.raw(['add', 'inc', 'increase', 'plus', 'delta', 'change']));
      addAll(source.raw(['sub', 'dec', 'decrease', 'minus', 'subtract']), negate: true);
      set.addAll(JsonFields.asMap(source.raw(['set', 'assign'])));
      toast ??= source.string(['toast', 'notify', 'notification', 'popup']);
    }

    read(fields);
    for (final item in fields.list(['effect', 'effects'])) {
      read(JsonFields(item));
    }

    final variable = fields.string(['var', 'variable', 'stat', 'flag']);
    if (variable != null && add.isEmpty && set.isEmpty && fields.has(['value'])) {
      final type = JsonFields.normalizeKey(declaredType ?? '');
      final value = fields.raw(['value']);
      if (const ['add', 'increase', 'inc'].contains(type) && JsonFields.asNumber(value) != null) {
        add[variable] = JsonFields.asNumber(value)!;
      } else if (_canonicalType(declaredType) == 'effects') {
        set[variable] = value;
      }
    }

    final effect = StoryEffect(add: add, set: set, toast: toast);
    return effect.isEmpty ? null : effect;
  }

  // -------------------------------------------------------------------------
  // Checks
  // -------------------------------------------------------------------------

  void _checkTargets(Map<String, StoryScene> scenes) {
    for (final scene in scenes.values) {
      for (final step in scene.steps) {
        final targets = switch (step) {
          GotoStep(:final scene) => [scene],
          BranchStep(:final cases, :final elseScene) => [
            for (final c in cases) c.scene,
            ?elseScene,
          ],
          ChoiceStep(:final options) => [for (final o in options) o.next],
          _ => const <String>[],
        };
        for (final target in targets) {
          if (target.isNotEmpty && !scenes.containsKey(target)) {
            warnings.add('scene "${scene.id}" leads to "$target", outside this chapter');
          }
        }
      }
    }
  }
}

/// The chapter object picked out of the document, and the whole-story
/// document around it (whose shared blocks the chapter inherits).
class _SelectedChapter {
  final Object? document;
  final Object? parent;

  const _SelectedChapter(this.document, this.parent);

  /// A map block from the parent, overridden key by key by the chapter's.
  Map<String, Object?> merged(List<String> names) => {
    ...JsonFields(parent).entries(names),
    ...JsonFields(document).entries(names),
  };

  /// The raw values of a block in the parent and in the chapter, in that order.
  List<Object?> rawBlocks(List<String> names) => [
    ?JsonFields(parent).raw(names),
    ?JsonFields(document).raw(names),
  ];
}
