import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/stories/data/parsing/story_catalog_parser.dart';
import 'package:islamic_app/features/stories/data/repositories/story_wardrobe_repository_impl.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Map<String, dynamic>> _bundledCatalog() =>
    ((jsonDecode(File('assets/stories/catalog.json').readAsStringSync()) as Map)['stories'] as List)
        .cast<Map<String, dynamic>>();

void main() {
  group('catalog wardrobe', () {
    test('The River Remembers dresses Aylin; every outfit is in b2_upload', () {
      final story = storiesFromRows(_bundledCatalog()).single;
      final wardrobe = story.wardrobe!;

      expect(wardrobe.character, 'aylin');
      expect(wardrobe.characterName, 'Aylin');
      expect(wardrobe.outfits.map((o) => o.name), ['Burgundy Knit', 'Tailored Coat', 'Blossom Satin']);
      expect(wardrobe.outfit(null).id, 'burgundy_knit');
      for (final outfit in wardrobe.outfits) {
        expect(File('b2_upload/${outfit.remotePath}').existsSync(), isTrue, reason: outfit.remotePath);
      }
    });

    test('a library row without a wardrobe keeps the bundled one', () {
      final bundled = storiesFromRows(_bundledCatalog());
      final remote = storiesFromRows([
        {
          'id': 'the_river_remembers',
          'title': 'The River Remembers',
          'story_chapters': [
            {'number': 1, 'title': 'Given to the Water', 'version': 5},
          ],
        },
      ]);
      final merged = withBundledFallbacks(remote, bundled).single;
      expect(merged.wardrobe, bundled.single.wardrobe);
      expect(merged.chapters.single.version, 5);
    });

    test('a wardrobe without usable outfits is ignored', () {
      final story = storiesFromRows([
        {
          'id': 'x',
          'title': 'X',
          'chapters': [{'number': 1}],
          'wardrobe': {
            'character': 'aylin',
            'outfits': [{'id': 'no_path'}],
          },
        },
      ]).single;
      expect(story.wardrobe, isNull);
    });
  });

  group('WardrobeCubit', () {
    late Story story;

    setUp(() => story = storiesFromRows(_bundledCatalog()).single);

    test('asks once, then remembers the outfit across launches', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = WardrobeCubit(StoryWardrobeRepositoryImpl(prefs));

      expect(cubit.hasChosen(story), isFalse);
      expect(cubit.outfitFor(story)!.id, 'burgundy_knit');

      cubit.choose(story, story.wardrobe!.outfits[2]);
      expect(cubit.hasChosen(story), isTrue);
      expect(cubit.outfitFor(story)!.id, 'blossom_satin');

      final relaunched = WardrobeCubit(StoryWardrobeRepositoryImpl(prefs));
      expect(relaunched.outfitFor(story)!.id, 'blossom_satin');
    });

    test('a story without a wardrobe never asks', () async {
      SharedPreferences.setMockInitialValues({});
      final cubit = WardrobeCubit(StoryWardrobeRepositoryImpl(await SharedPreferences.getInstance()));
      const plain = Story(id: 'p', title: 'P', chapters: [ChapterInfo(number: 1, title: 'One')]);
      expect(cubit.hasChosen(plain), isTrue);
      expect(cubit.outfitFor(plain), isNull);
    });
  });
}
