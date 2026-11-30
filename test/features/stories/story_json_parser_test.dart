import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/stories/data/parsing/story_json_parser.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

const _parser = StoryJsonParser();

ChapterScript _parse(Object? doc, {int number = 1}) =>
    _parser.parseChapter(doc, storyId: 'test', number: number);

Object? _file(String path) => jsonDecode(File(path).readAsStringSync());

void main() {
  group('The River Remembers', () {
    const path = 'assets/stories/the_river_remembers';

    test('each episode is one chapter, from its dream to its end card', () {
      final titles = ['Given to the Water', 'Seven Knots', 'The Return'];
      final starts = ['s00_dream_throne', 'ep2_dream_bank', 'e3_dream_warning'];
      final counts = [28, 21, 33];
      for (final n in [1, 2, 3]) {
        final script = _parse(_file('$path/ch$n.json'), number: n);
        expect(script.warnings, isEmpty, reason: 'ch$n');
        expect(script.title, titles[n - 1]);
        expect(script.startSceneId, starts[n - 1]);
        expect(script.scenes, hasLength(counts[n - 1]), reason: 'every part, not only part $n');
      }
    });

    test('parts open with a title card; dreams get dream light', () {
      final script = _parse(_file('$path/ch1.json'));

      expect(script.scenes['s00_dream_throne']!.title, 'The Basket');
      expect(script.scenes['s00_dream_throne']!.titleLabel, 'The Dream');
      expect(script.scenes['s08_manor']!.titleLabel, 'Knot One');
      expect(script.scenes['e1_night']!.titleLabel, 'Knot Two');
      expect(script.scenes['s05b_prologue']!.title, 'Meanwhile');
      expect(script.scenes['s05b_prologue']!.titleLabel, isNull);
      expect(script.scenes['s01_dream_house']!.title, isNull);
      expect(script.scenes['s00_dream_throne']!.ambience, 'dream');
    });

    test('every background points at its uploaded PNG, and comes to life', () {
      for (final n in [1, 2, 3]) {
        final script = _parse(_file('$path/ch$n.json'), number: n);
        final keys = {
          for (final scene in script.scenes.values) ...[
            ?scene.background,
            for (final step in scene.steps.whereType<LineStep>()) ?step.background,
          ],
        };
        for (final key in keys.where((k) => !k.startsWith('dream_'))) {
          final path = script.assets.background(key)!.remotePath!;
          expect(path, endsWith('.png'), reason: key);
          expect(File('b2_upload/$path').existsSync(), isTrue, reason: path);
          expect(script.living[key]?.layers, isNotEmpty, reason: key);
        }
      }
      final ch1 = _parse(_file('$path/ch1.json'));
      final candle = ch1.living['maid_room_candle']!;
      expect(candle.width, 941);
      expect(candle.layers.first.kind, LivingKind.glow);
      expect(candle.layers.first.flicker, Flicker.candle);
      expect(candle.layers.last.area, [0, 0.02, 0.25, 0.5]);
      expect(ch1.living['manor_exterior']!.layers.map((l) => l.kind), contains(LivingKind.rain));
      final manor = ch1.scenes['s08_manor']!.steps.whereType<LineStep>().toList();
      expect([for (final step in manor.take(3)) step.background], ['manor_exterior', 'manor_exterior', 'manor_burned_room']);

      final ch3 = _parse(_file('$path/ch3.json'), number: 3);
      expect(ch3.assets.background('manor_courtyard')!.remotePath, endsWith('manor_courtyard_ep3.png'));
      expect(ch3.scenes['ep2_cold_open']!.background, 'sanatorium_leyla_room');
    });

    test('relationship meters flash like stats', () {
      final script = _parse(_file('$path/ch1.json'));
      expect(script.stats['aff_julian']!.label, 'Julian');
      expect(script.stats['bond_mira']!.start, 0);
    });

    test('the Prophet at the well and the dream figures are never drawn', () {
      final script = _parse(_file('$path/ch3.json'), number: 3);
      for (final id in ['stranger', 'driver', 'mother', 'sister', 'queen', 'servant']) {
        expect(script.characters[id]!.visible, isFalse, reason: id);
        expect(script.assets.sprite(id), isNull, reason: id);
      }
      final line = script.scenes['e3_dream_well']!.steps
          .whereType<LineStep>()
          .firstWhere((s) => s.speaker == 'stranger');
      expect(line.source, 'Quran 28:23');
    });

    test('art comes from Backblaze; the throne hall reuses the uploaded hall', () {
      final script = _parse(_file('$path/ch1.json'));
      final hall = script.assets.background('dream_throne_hall_night')!;

      expect(hall.remotePath, 'stories/the_river_remembers/backgrounds/dream_ep_1/dream_pharaoh_hall.webp');
      expect(File('b2_upload/${hall.remotePath}').existsSync(), isTrue);
      expect(
        script.assets.background('nene_kitchen')!.remotePath,
        'stories/the_river_remembers/backgrounds/nene_kitchen.webp',
      );
      final aylin = script.assets.sprite('aylin', 'smile')!;
      expect(aylin.remotePath, startsWith('stories/the_river_remembers/characters/aylin'));
      expect(File('b2_upload/${aylin.remotePath}').existsSync(), isTrue);
    });

    test('in the dreams only Aylin is drawn, with her thoughts', () {
      for (final n in [1, 2, 3]) {
        final script = _parse(_file('$path/ch$n.json'), number: n);
        expect(script.protagonist, 'aylin');
        final dreams = script.scenes.values.where((s) => s.background!.startsWith('dream_'));
        expect(dreams, isNotEmpty);
        for (final scene in dreams) {
          final lines = scene.steps.whereType<LineStep>();
          final figures = {for (final line in lines) ?script.figureOf(line)};
          final drawn = figures.where((id) => script.assets.sprite(id) != null);
          expect(drawn, {'aylin'}, reason: '${scene.id} shows only Aylin');
        }
      }
    });

    test('every sprite a chapter shows is in b2_upload', () {
      for (final n in [1, 2, 3]) {
        final script = _parse(_file('$path/ch$n.json'), number: n);
        final sprites = script.requiredAssets().where((a) => a.kind == StoryAssetKind.character);
        expect(sprites, isNotEmpty);
        for (final sprite in sprites) {
          expect(File('b2_upload/${sprite.remotePath}').existsSync(), isTrue, reason: sprite.remotePath);
        }
      }
      final ch1 = _parse(_file('$path/ch1.json'));
      expect(ch1.assets.sprite('theo', 'soft')!.remotePath, endsWith('characters/theo_shy.png'));
      expect(ch1.assets.sprite('theo', 'smirk')!.remotePath, endsWith('characters/theo.png'));
      expect(ch1.assets.sprite('woman')!.remotePath, endsWith('characters/leyla.png'));
    });

    test('the scenarios as written parse too, parts and all', () {
      final raw = _parse(_file('docs/the_river_remembers_ep2.json'), number: 2);
      expect(raw.scenes, hasLength(21), reason: 'scene chapter tags are parts here');
      expect(raw.title, 'Seven Knots');
      expect(raw.scenes['e2_wake']!.title, 'Seven Knots');

      final ep3 = _parse(_file('docs/the_river_remembers_ep3.json'), number: 3);
      final branches = ep3.scenes.values.expand((s) => s.steps).whereType<BranchStep>();
      expect(branches.where((b) => b.elseScene == null), isNotEmpty,
          reason: '"else": "continue" carries on');
      expect(branches.map((b) => b.elseScene), isNot(contains('continue')));
    });
  });

  group('older story files', () {
    test('a whole-story file yields only the scenes tagged with the chapter', () {
      final doc = {
        'meta': {'title': 'The River Remembers', 'start_scene': 's01_dream_house'},
        'scenes': {
          's01_dream_house': {'chapter': 1, 'chapter_title': 'The Basket', 'steps': ['One.']},
          's10_night': {'chapter': 2, 'chapter_title': 'Night', 'steps': ['Two.']},
          's11_dream_well': {'chapter': 3, 'chapter_title': 'The Well', 'steps': ['Three.']},
        },
      };
      final ch1 = _parse(doc);
      final ch3 = _parse(doc, number: 3);

      expect(ch1.scenes.keys, contains('s01_dream_house'));
      expect(ch1.scenes.keys, isNot(contains('s10_night')));
      expect(ch1.title, 'The Basket');
      expect(ch3.scenes.keys, contains('s11_dream_well'));
    });

    test('every legacy chapter parses, with its choices and branches', () {
      for (var n = 1; n <= 6; n++) {
        final script = _parse(_file('docs/legacy/aylin_bundled_chapters/ch$n.json'), number: n);
        expect(script.scenes, isNotEmpty, reason: 'ch$n');
      }
      final hub = _parse(_file('docs/legacy/aylin_bundled_chapters/ch2.json'), number: 2);
      final steps = hub.scenes.values.expand((s) => s.steps);
      expect(steps.whereType<ChoiceStep>(), isNotEmpty);
      expect(steps.whereType<BranchStep>(), isNotEmpty);
      expect(hub.stats['belief']!.label, 'Belief');
      expect(hub.variables['belief'], 40);
    });
  });

  group('lenient reading', () {
    test('synonyms, camelCase keys and inferred step types', () {
      final script = _parse({
        'meta': {'startScene': 'gate'},
        'nodes': [
          {
            'id': 'gate',
            'bg': 'city_gate',
            'lines': [
              'The gate is closed.',
              {'kind': 'say', 'who': 'guard', 'body': 'Who goes there?'},
              {'text': 'A friend.', 'speaker': {'id': 'aylin', 'name': 'Aylin'}},
              {
                'question': 'What now?',
                'answers': [
                  {'label': 'Wait', 'to': 'wait', 'add': {'patience': '2'}},
                  {
                    'label': 'Climb',
                    'to': 'wall',
                    'requires': 'courage >= 50',
                    'locked_text': 'Not brave enough yet',
                  },
                ],
              },
            ],
          },
          {'id': 'wait', 'steps': [{'type': 'finish', 'ending': 'patient'}]},
          {'id': 'wall', 'steps': [{'type': 'jump', 'target': 'wait'}]},
        ],
      });

      expect(script.startSceneId, 'gate');
      final gate = script.scenes['gate']!;
      expect(gate.background, 'city_gate');

      final lines = gate.steps.whereType<LineStep>().toList();
      expect(lines[0].kind, LineKind.narration);
      expect(lines[1].kind, LineKind.dialogue);
      expect(lines[1].speaker, 'guard');
      expect(lines[2].speaker, 'aylin');

      final choice = gate.steps.whereType<ChoiceStep>().single;
      expect(choice.prompt, 'What now?');
      expect(choice.options[0].effect!.add, {'patience': 2});
      expect(choice.options[1].requires.single.op, ConditionOp.greaterOrEqual);
      expect(choice.options[1].requires.single.value, 50);
      expect(choice.options[1].lockHint, 'Not brave enough yet');

      expect(script.scenes['wait']!.steps.single, isA<EndStep>());
      expect((script.scenes['wall']!.steps.single as GotoStep).scene, 'wait');
    });

    test('shorthand conditions and one-variable effect steps', () {
      final script = _parse({
        'scenes': {
          'a': {
            'steps': [
              {'type': 'set', 'var': 'met', 'value': 'yes'},
              {'type': 'add', 'var': 'trust', 'value': 3},
              {
                'type': 'branch',
                'cases': [
                  {'when': {'trust': {'>': 2}, 'met': 'yes'}, 'then': 'b'},
                ],
                'otherwise': 'c',
              },
              {'type': 'if', 'if': ['!met'], 'goto': 'c'},
            ],
          },
          'b': {'steps': ['B']},
          'c': {'steps': ['C']},
        },
      });

      final steps = script.scenes['a']!.steps;
      expect((steps[0] as EffectsStep).effect!.set, {'met': 'yes'});
      expect((steps[1] as EffectsStep).effect!.add, {'trust': 3});

      final branch = steps[2] as BranchStep;
      expect(branch.cases.single.conditions, hasLength(2));
      expect(branch.resolve({'trust': 3, 'met': 'yes'}), 'b');
      expect(branch.resolve({'trust': 1, 'met': 'yes'}), 'c');

      // `{ if, goto }` without cases: the `if` is the case test.
      final single = steps[3] as BranchStep;
      expect(single.conditions, isEmpty);
      expect(single.resolve({'met': 0}), 'c');
      expect(single.resolve({'met': 1}), isNull);
    });

    test('a bare list of lines is one scene', () {
      final script = _parse([
        'First line.',
        {'speaker': 'nene', 'text': 'Second line.'},
      ]);

      expect(script.scenes.keys, ['start']);
      expect(script.scenes['start']!.steps, hasLength(2));
    });

    test('a chapters array picks the requested chapter and inherits shared blocks', () {
      final script = _parse({
        'characters': {'nene': 'Nene Fatma'},
        'chapters': [
          {'title': 'One', 'scenes': {'x': {'steps': ['one']}}},
          {'title': 'Two', 'scenes': {'y': {'steps': ['two']}}},
        ],
      }, number: 2);

      expect(script.title, 'Two');
      expect(script.scenes.keys, ['y']);
      expect(script.speakerName('nene'), 'Nene Fatma');
    });

    test('row-style scenes become steps', () {
      final script = _parse({
        'scenes': [
          {'id': 'start', 'speaker': 'Nana', 'body': 'Come, pray with me.', 'choices': [
            {'label': 'Coming', 'next': 'wudu'},
          ]},
          {'id': 'wudu', 'body': 'Cool water on her face.', 'next': 'start'},
        ],
      });

      final start = script.scenes['start']!.steps;
      expect(start.first, isA<LineStep>());
      expect(start.last, isA<ChoiceStep>());
      expect(script.scenes['wudu']!.steps.last, isA<GotoStep>());
    });

    test('unknown step types are inferred and reported', () {
      final script = _parse({
        'scenes': {'a': {'steps': [{'type': 'whisper', 'text': 'psst', 'speaker': 'x'}]}},
      });

      expect(script.scenes['a']!.steps.single, isA<LineStep>());
      expect(script.warnings.single, contains('unknown type "whisper"'));
    });

    test('asset declarations: base folder, URLs, expression sprites, hidden characters', () {
      final script = _parse({
        'characters': {
          'nene': {'name': 'Nene', 'sprites': {'default': 'nene.webp', 'smile': 'nene_smile.webp'}},
          'ghost': {'name': 'Ghost', 'show': false},
          'guard': {'name': 'Guard'},
        },
        'assets': {
          'base': '/stories/demo/',
          'backgrounds': {
            'hall': {'path': 'bg/hall.webp', 'fallback': 'assets/art/hall.webp'},
            'sky': 'https://cdn.example.com/sky.webp',
          },
        },
        'scenes': {'a': {'steps': ['x']}},
      });
      final assets = script.assets;

      expect(assets.background('hall')!.remotePath, 'stories/demo/bg/hall.webp');
      expect(assets.background('hall')!.bundledPath, 'assets/art/hall.webp');
      expect(assets.background('sky')!.remotePath, 'https://cdn.example.com/sky.webp');
      expect(assets.background('river')!.remotePath, 'stories/demo/backgrounds/river.webp');
      expect(assets.sprite('nene', 'smile')!.remotePath, 'stories/demo/nene_smile.webp');
      expect(assets.sprite('nene', 'sad')!.remotePath, 'stories/demo/nene.webp');
      expect(assets.sprite('guard')!.remotePath, 'stories/demo/characters/guard.webp');
      expect(assets.sprite('ghost'), isNull);
    });

    test('broken documents are rejected with a reason', () {
      expect(() => _parse('{not json'), throwsFormatException);
      expect(() => _parse({'meta': {'title': 'Empty'}}), throwsFormatException);
      expect(() => _parse({'chapters': []}, number: 3), throwsFormatException);
    });
  });
}
