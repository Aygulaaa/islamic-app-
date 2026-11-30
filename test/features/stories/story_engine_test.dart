import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/stories/data/parsing/story_json_parser.dart';
import 'package:islamic_app/features/stories/domain/engine/story_engine.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';

ChapterScript _script(Map<String, Object?> doc) =>
    const StoryJsonParser().parseChapter(doc, storyId: 'test', number: 1);

StoryEngine _engine(ChapterScript script, {String? scene, Map<String, dynamic>? values}) =>
    StoryEngine(StoryState(script: script, sceneId: scene ?? script.startSceneId, values: values));

/// Taps through lines and picks the first available option until the chapter
/// ends; returns the end and how many beats it took.
(ChapterEndStop, int) _playThrough(StoryEngine engine) {
  for (var beats = 0; beats < 5000; beats++) {
    switch (engine.next()) {
      case final LineStop stop:
        engine.pass(stop);
      case TitleStop():
        engine.passTitle();
      case ChoiceStop(:final step):
        final option = step.options.firstWhere(engine.isAvailable, orElse: () => step.options.first);
        if (!engine.choose(option)) fail('no available option in ${engine.state.sceneId}');
      case final ChapterEndStop end:
        return (end, beats);
    }
  }
  fail('the chapter never ended');
}

final _demo = _script({
  'stats': {'belief': {'label': 'Belief', 'start': 40}},
  'variables': {'path': ''},
  'scenes': {
    'start': {
      'steps': [
        {'type': 'narration', 'text': 'Dawn.', 'effect': {'add': {'belief': 5}}},
        {'type': 'dialogue', 'speaker': 'nene', 'text': 'Only if you believe.', 'if': [{'var': 'belief', 'op': '>=', 'value': 60}]},
        {
          'type': 'choice',
          'prompt': 'Which way?',
          'options': [
            {'text': 'River', 'goto': 'river', 'add': {'belief': 70}, 'set': {'path': 'river'}},
            {'text': 'Locked', 'goto': 'river', 'requires': [{'var': 'belief', 'op': '>', 'value': 90}], 'lock_hint': 'Believe more'},
          ],
        },
      ],
    },
    'river': {
      'steps': [
        {'type': 'effects', 'toast': 'The river listens'},
        {
          'type': 'branch',
          'cases': [{'if': [{'var': 'path', 'op': '==', 'value': 'forest'}], 'goto': 'forest'}],
        },
        {'type': 'narration', 'text': 'Water.'},
        {'type': 'goto', 'scene': 'next_chapter_scene'},
      ],
    },
    'forest': {'steps': [{'type': 'end', 'ending_id': 'forest', 'title': 'Trees'}]},
  },
});

void main() {
  test('lines show one by one; their effects fire when passed', () {
    final engine = _engine(_demo);

    final first = engine.next() as LineStop;
    expect(first.step.text, 'Dawn.');
    expect(engine.state.number('belief'), 40, reason: 'not applied while shown');

    engine.pass(first);
    expect(engine.state.number('belief'), 45);
    // belief 45 < 60: the conditional line is skipped.
    expect(engine.next(), isA<ChoiceStop>());
  });

  test('locked options stay locked; choosing applies effects, clamps stats, notes the change', () {
    final engine = _engine(_demo);
    engine.pass(engine.next() as LineStop);
    final choice = (engine.next() as ChoiceStop).step;

    expect(engine.isAvailable(choice.options[1]), isFalse);
    expect(engine.choose(choice.options[1]), isFalse);
    engine.state.takeNotes();

    expect(engine.choose(choice.options[0]), isTrue);
    expect(engine.state.number('belief'), 100, reason: '45 + 70 clamps to 100');
    expect(engine.state.values['path'], 'river');
    expect(engine.state.takeNotes(), ['Belief +55']);
  });

  test('silent effects, a branch with no match and a goto out of the chapter', () {
    final engine = _engine(_demo, scene: 'river');

    final line = engine.next() as LineStop;
    expect(line.step.text, 'Water.', reason: 'unmatched branch falls through');
    expect(engine.state.takeNotes(), ['The river listens']);

    engine.pass(line);
    final end = engine.next() as ChapterEndStop;
    expect(end.nextScene, 'next_chapter_scene');
    expect(end.endingId, isEmpty);
  });

  test('a branch match and an end step', () {
    final engine = _engine(_demo, scene: 'river', values: {'path': 'forest'});

    final end = engine.next() as ChapterEndStop;
    expect(end.endingId, 'forest');
    expect(end.title, 'Trees');
  });

  test('a scene that runs out of steps ends the chapter', () {
    final engine = _engine(_script({'scenes': {'a': {'steps': ['Only line.']}}}));
    engine.pass(engine.next() as LineStop);
    expect(engine.next(), isA<ChapterEndStop>());
  });

  test('gotos that loop forever end the chapter instead of hanging', () {
    final engine = _engine(_script({
      'scenes': {
        'a': {'steps': [{'type': 'goto', 'scene': 'b'}]},
        'b': {'steps': [{'type': 'goto', 'scene': 'a'}]},
      },
    }));
    expect(engine.next(), isA<ChapterEndStop>());
  });

  test('carried values override the chapter defaults', () {
    final state = StoryState(script: _demo, sceneId: 'start', values: {'belief': 77});
    expect(state.number('belief'), 77);
    expect(state.values['path'], '');
  });

  test('a scene that opens a part shows its title card once, before its first beat', () {
    final script = _script({
      'scenes': {
        'a': {
          'title': 'The Dream',
          'title_label': 'Part One',
          'steps': [
            'Line one.',
            {'type': 'choice', 'options': [{'text': 'Again', 'goto': 'a'}]},
          ],
        },
      },
    });
    final engine = _engine(script);

    final title = engine.next() as TitleStop;
    expect((title.title, title.label), ('The Dream', 'Part One'));
    expect(engine.next(), isA<TitleStop>(), reason: 'it waits for the reader');
    engine.passTitle();
    engine.pass(engine.next() as LineStop);
    engine.choose((engine.next() as ChoiceStop).step.options.single);
    expect(engine.next(), isA<TitleStop>(), reason: 'entering the scene again');

    final resumed = _engine(script)..state.stepIndex = 1;
    resumed.state.titleSeen = true;
    expect(resumed.next(), isA<ChoiceStop>(), reason: 'a bookmark past the title');
    expect(
      StoryEngine(StoryState(script: script, sceneId: 'a', stepIndex: 1)).next(),
      isA<ChoiceStop>(),
    );
  });

  // "Not Yet" (end_appeal) needs proof < 3, or < 4 on the "slip" approach,
  // when Episode 3 reaches s19_branch; every path collects at least 7 by
  // then. The scenario's thresholds would have to change for it to show.
  const unreachableByDesign = {'end_appeal'};

  group('The River Remembers', () {
    final episodes = [
      for (final n in [1, 2, 3])
        const StoryJsonParser().parseChapter(
          jsonDecode(File('assets/stories/the_river_remembers/ch$n.json').readAsStringSync()),
          storyId: 'the_river_remembers',
          number: n,
        ),
    ];

    test('the episodes parse without a single guess or skip', () {
      for (final script in episodes) {
        expect(script.warnings, isEmpty, reason: script.title);
      }
    });

    test('the three episodes play one after another, whatever the reader picks', () {
      final random = Random(7);
      final visited = [for (final _ in episodes) <String>{}];
      final endings = <String>{};

      for (var run = 0; run < 600; run++) {
        Map<String, dynamic>? carried;
        for (final (index, script) in episodes.indexed) {
          final engine = _engine(script, values: carried);
          ChapterEndStop? end;
          for (var beats = 0; end == null; beats++) {
            if (beats > 5000) fail('episode ${index + 1} never ended');
            visited[index].add(engine.state.sceneId);
            switch (engine.next()) {
              case final LineStop stop:
                engine.pass(stop);
              case TitleStop():
                engine.passTitle();
              case ChoiceStop(:final step):
                final open = step.options.where(engine.isAvailable).toList();
                if (open.isEmpty) fail('every option is locked in ${engine.state.sceneId}');
                engine.choose(open[random.nextInt(open.length)]);
              case final ChapterEndStop stop:
                end = stop;
            }
          }
          expect(end.endingId, isNotEmpty, reason: 'episode ${index + 1} ends on its end card');
          expect(end.nextScene, isNull);
          if (index == 2) endings.add(end.endingId);
          carried = engine.state.values;
        }
      }

      // Scenes with something to read; a scene that only branches is passed
      // through without stopping.
      for (final (index, script) in episodes.indexed) {
        final readable = {
          for (final MapEntry(:key, :value) in script.scenes.entries)
            if (value.steps.any((s) => s is LineStep || s is ChoiceStep)) key,
        };
        expect(readable.difference(visited[index]).difference(unreachableByDesign), isEmpty,
            reason: 'episode ${index + 1}: scenes no run reached');
      }
      expect(endings, {'what_the_river_took', 'both_wings', 'clean_verdict', 'open_hands', 'quiet_room'});
    });
  });

  test('every legacy chapter, with its choices and branches, reaches an end', () {
    for (var n = 1; n <= 6; n++) {
      final doc = jsonDecode(File('docs/legacy/aylin_bundled_chapters/ch$n.json').readAsStringSync());
      final script = const StoryJsonParser().parseChapter(doc, storyId: 's', number: n);
      final (end, _) = _playThrough(_engine(script));
      expect(end, isA<ChapterEndStop>(), reason: 'ch$n');
    }
  });
}
