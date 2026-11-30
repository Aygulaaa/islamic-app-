import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/stories/data/parsing/story_json_parser.dart';
import 'package:islamic_app/features/stories/domain/engine/story_engine.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_art.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_bundle.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_reader_cubit.dart';

ChapterBundle _bundle() {
  final script = const StoryJsonParser().parseChapter({
    'meta': {'background': 'hall'},
    'stats': {'courage': {'label': 'Courage'}},
    'scenes': {
      'a': {
        'background': 'street',
        'ambience': 'embers',
        'steps': [
          'One.',
          {'text': 'Two.', 'bg': 'roof'},
          {
            'type': 'choice',
            'options': [
              {'text': 'Go', 'goto': 'b', 'add': {'courage': 10}},
            ],
          },
        ],
      },
      'b': {'steps': ['Three.']},
    },
  }, storyId: 's', number: 1);
  return ChapterBundle(
    story: const Story(id: 's', title: 'S', chapters: [ChapterInfo(number: 1, title: 'One')]),
    chapterIndex: 0,
    script: script,
    art: ChapterArt(),
  );
}

void main() {
  test('walks lines, choices and back, tracking the art of each beat', () {
    final reader = StoryReaderCubit(_bundle());

    expect((reader.state.stop as LineStop).step.text, 'One.');
    expect(reader.state.background, 'street');
    expect(reader.state.ambience, 'embers');
    expect(reader.state.canGoBack, isFalse);

    reader.next();
    expect(reader.state.background, 'roof', reason: 'a step can override the scene art');

    reader.next();
    final choice = (reader.state.stop as ChoiceStop).step;
    reader.choose(choice.options.single);

    expect((reader.state.stop as LineStop).step.text, 'Three.');
    expect(reader.state.background, 'hall', reason: 'chapter default');
    expect(reader.state.values['courage'], 10);
    expect(reader.state.toast, 'Courage +10');
    expect(reader.state.canGoBack, isTrue);

    reader.back();
    expect(reader.state.stop, isA<ChoiceStop>());
    expect(reader.state.values['courage'], 0);
    expect(reader.state.canGoBack, isFalse);
  });

  test('the end of the chapter keeps the last art', () {
    final reader = StoryReaderCubit(_bundle(), sceneId: 'b');
    reader.next();

    expect(reader.state.stop, isA<ChapterEndStop>());
    expect(reader.state.background, 'hall');
  });

  test('resumes at a bookmark, and ignores one that points elsewhere', () {
    final resumed = StoryReaderCubit(_bundle(), sceneId: 'a', step: 1, values: {'courage': 5});
    expect((resumed.state.stop as LineStop).step.text, 'Two.');
    expect(resumed.state.values['courage'], 5);

    final stale = StoryReaderCubit(_bundle(), sceneId: 'gone', step: 4);
    expect((stale.state.stop as LineStop).step.text, 'One.');
  });

  test('replay starts the chapter over with its defaults', () {
    final reader = StoryReaderCubit(_bundle(), sceneId: 'b', values: {'courage': 50});
    reader.replay();

    expect(reader.state.sceneId, 'a');
    expect(reader.state.values['courage'], 0);
  });

  test('each toast gets a new id, so the same note twice shows twice', () {
    final reader = StoryReaderCubit(_bundle(), sceneId: 'a', step: 2);
    final choice = (reader.state.stop as ChoiceStop).step.options.single;

    reader.choose(choice);
    final first = reader.state.toastId;
    reader.back();
    reader.choose(choice);

    expect(reader.state.toastId, greaterThan(first));
    expect(reader.state.toast, 'Courage +10');
  });

  test('beat keys differ from beat to beat', () {
    final reader = StoryReaderCubit(_bundle());
    final keys = <String>{reader.state.beatKey};
    reader.next();
    keys.add(reader.state.beatKey);
    reader.next();
    keys.add(reader.state.beatKey);
    expect(keys, hasLength(3));
  });

  test('a title card waits for a tap; a replay keeps the values carried in', () {
    final script = const StoryJsonParser().parseChapter({
      'stats': {'courage': {'label': 'Courage'}},
      'scenes': {
        'a': {
          'title': 'Knot One',
          'steps': [
            {'text': 'Brave.', 'add': {'courage': 5}},
          ],
        },
      },
    }, storyId: 's', number: 2);
    final reader = StoryReaderCubit(
      ChapterBundle(
        story: const Story(id: 's', title: 'S', chapters: [ChapterInfo(number: 1, title: 'One')]),
        chapterIndex: 0,
        script: script,
        art: ChapterArt(),
      ),
      values: {'courage': 30, 'from_episode_one': 'yes'},
    );

    expect((reader.state.stop as TitleStop).title, 'Knot One');
    reader.next();
    expect((reader.state.stop as LineStop).step.text, 'Brave.');
    reader.next();
    expect(reader.state.values['courage'], 35);

    reader.replay();
    expect(reader.state.stop, isA<TitleStop>());
    expect(reader.state.values['courage'], 30);
    expect(reader.state.values['from_episode_one'], 'yes');
  });

  group('the stage', () {
    ChapterBundle talk() => ChapterBundle(
      story: const Story(id: 's', title: 'S', chapters: [ChapterInfo(number: 1, title: 'One')]),
      chapterIndex: 0,
      script: const StoryJsonParser().parseChapter({
        'meta': {'protagonist': 'aylin'},
        'characters': {'aylin': 'Aylin', 'iris': 'Iris', 'theo': 'Theo', 'ghost': {'show': false}},
        'scenes': {
          'a': {
            'background': 'hall',
            'steps': [
              {'speaker': 'iris', 'text': 'Coffee?'},
              {'speaker': 'aylin', 'text': 'Please.'},
              'She poured.',
              {'speaker': 'iris', 'expression': 'smirk', 'text': 'Strong.'},
              {'speaker': 'ghost', 'text': 'Boo.'},
              {'type': 'thought', 'text': 'Who said that?'},
              {'speaker': 'theo', 'text': 'Me.'},
              {'text': 'Outside.', 'bg': 'yard'},
              {'speaker': 'theo', 'text': 'Cold.'},
            ],
          },
        },
      }, storyId: 's', number: 1),
      art: ChapterArt(),
    );

    test('the main character keeps to the left; whoever she talks with stands on the right', () {
      final reader = StoryReaderCubit(talk());
      final casts = <StageCast>[reader.state.cast];
      for (var i = 0; i < 8; i++) {
        reader.next();
        casts.add(reader.state.cast);
      }

      expect(casts[0], const StageCast(left: 'iris', speaker: 'iris', expressions: {'iris': null}),
          reason: 'alone, the first speaker stands on the left');
      expect((casts[1].left, casts[1].right, casts[1].speaker), ('aylin', 'iris', 'aylin'),
          reason: 'she takes the left; Iris moves to the right');
      expect((casts[2].left, casts[2].right, casts[2].speaker), ('aylin', 'iris', null),
          reason: 'the narrator speaks: both stay, nobody talks');
      expect((casts[3].right, casts[3].speaker, casts[3].expressions['iris']), ('iris', 'iris', 'smirk'));
      expect(casts[4].speaker, isNull, reason: 'hidden characters never come on stage');
      expect((casts[5].left, casts[5].speaker), ('aylin', 'aylin'), reason: 'her thoughts are hers');
      expect((casts[6].left, casts[6].right), ('aylin', 'theo'), reason: 'a newcomer takes the right');
      expect(casts[7], StageCast.empty, reason: 'a new place clears the stage');
      expect(casts[8], const StageCast(left: 'theo', speaker: 'theo', expressions: {'theo': null}));
    });

    test('two others: the first on the left, the one answering on the right', () {
      const empty = StageCast.empty;
      final cast = empty.speak('julian', protagonist: 'aylin').speak('theo', protagonist: 'aylin');
      expect((cast.left, cast.right), ('julian', 'theo'));
      final third = cast.speak('iris', protagonist: 'aylin');
      expect((third.left, third.right), ('iris', 'theo'), reason: 'replaces the one who spoke before');
      final her = third.speak('aylin', protagonist: 'aylin');
      expect((her.left, her.right), ('aylin', 'iris'), reason: 'the latest speaker stays with her');
      expect(her.sideOf('iris'), StageSide.right);
      expect(her.sideOf('theo'), isNull);
    });
  });
}
