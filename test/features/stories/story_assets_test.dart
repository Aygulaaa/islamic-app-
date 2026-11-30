import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/stories/data/datasources/backblaze/b2_url_builder.dart';
import 'package:islamic_app/features/stories/data/datasources/story_file_store.dart';
import 'package:islamic_app/features/stories/data/parsing/story_json_parser.dart';
import 'package:islamic_app/features/stories/data/repositories/story_asset_repository_impl.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_art.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/entities/wardrobe.dart';
import 'package:islamic_app/features/stories/domain/repositories/chapter_repository.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';
import 'package:islamic_app/features/stories/domain/usecases/prepare_chapter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeFiles implements StoryFileStore {
  final saved = <String>{};
  final failing = <String>{};
  final downloads = <Uri>[];
  Set<String>? kept;

  @override
  Future<File?> file(String storyId, String remotePath) async =>
      saved.contains(remotePath) ? File('/saved/$remotePath') : null;

  @override
  Future<File?> download(String storyId, String remotePath, Uri url) async {
    downloads.add(url);
    if (failing.contains(remotePath)) return null;
    saved.add(remotePath);
    return File('/downloaded/$remotePath');
  }

  @override
  Future<void> retainOnly(String storyId, Set<String> keep) async => kept = keep;

  @override
  Future<void> purge(String storyId) async => saved.clear();
}

B2UrlBuilder _urls(String base) => B2UrlBuilder(
  B2Config(downloadBaseUrl: base),
  SupabaseClient('https://example.supabase.co', 'anon-key'),
);

/// A private bucket whose Edge Function answers with [answer], or fails
/// while it is null.
class _PrivateBucket extends B2UrlBuilder {
  Map<String, Object>? answer;
  var requests = 0;

  _PrivateBucket(this.answer)
    : super(
        const B2Config(downloadBaseUrl: '', tokenFunction: 'b2-download-token'),
        SupabaseClient('https://example.supabase.co', 'anon-key'),
      );

  @override
  Future<Object?> fetchToken() async {
    requests++;
    return answer ?? (throw Exception('offline'));
  }
}

Map<String, Object> _token(String value, {int expiresIn = 3600}) => {
  'downloadUrl': 'https://f005.backblazeb2.com',
  'bucketName': 'AppAssets1234',
  'token': value,
  'expiresIn': expiresIn,
};

const _hall = StoryAsset(
  kind: StoryAssetKind.background,
  key: 'hall',
  remotePath: 'main character/hall.webp',
);
const _river = StoryAsset(
  kind: StoryAssetKind.background,
  key: 'river',
  remotePath: 'backgrounds/river.webp',
  bundledPath: 'assets/art/river.webp',
);
const _bundledOnly = StoryAsset(
  kind: StoryAssetKind.background,
  key: 'well',
  bundledPath: 'assets/art/well.webp',
);

void main() {
  group('Backblaze URLs', () {
    test('a public bucket: base URL plus the encoded path', () async {
      final url = await _urls('https://f005.backblazeb2.com/file/AppAssets1234/').url(
        'main character/aylin.webp',
      );
      expect(url.toString(), 'https://f005.backblazeb2.com/file/AppAssets1234/main%20character/aylin.webp');
    });

    test('absolute URLs pass through; no bucket configured means no URL', () async {
      expect(
        (await _urls('').url('https://cdn.example.com/a.webp')).toString(),
        'https://cdn.example.com/a.webp',
      );
      expect(await _urls('').url('backgrounds/a.webp'), isNull);
    });

    test('a private bucket: one token for every path, the same future when asked again', () async {
      final bucket = _PrivateBucket(_token('t1'));

      final cover = bucket.url('stories/x/cover.webp');
      expect(bucket.url('stories/x/cover.webp'), same(cover));
      final hall = await bucket.url('stories/x/main character/hall.webp');

      expect(
        (await cover).toString(),
        'https://f005.backblazeb2.com/file/AppAssets1234/stories/x/cover.webp?Authorization=t1',
      );
      expect(hall.toString(), contains('/main%20character/hall.webp?Authorization=t1'));
      expect(bucket.requests, 1);
    });

    test('a token about to expire is replaced, and so are the URLs carrying it', () async {
      // Under the five-minute margin, so stale as soon as it arrives.
      final bucket = _PrivateBucket(_token('t1', expiresIn: 60));
      final first = await bucket.url('a.webp');
      bucket.answer = _token('t2');
      final second = await bucket.url('a.webp');

      expect(first!.queryParameters['Authorization'], 't1');
      expect(second!.queryParameters['Authorization'], 't2');
      expect(bucket.requests, 2);
    });

    test('no token: no URL, not remembered, and no new request right away', () async {
      final bucket = _PrivateBucket(null);

      final first = bucket.url('a.webp');
      expect(await first, isNull);
      final second = bucket.url('a.webp');
      expect(second, isNot(same(first)));
      expect(await second, isNull);
      expect(bucket.requests, 1);
    });
  });

  group('StoryAssetRepositoryImpl', () {
    test('saved files, fresh downloads and bundled fallbacks', () async {
      final files = _FakeFiles()
        ..saved.add('main character/hall.webp')
        ..failing.add('backgrounds/river.webp');
      final repository = StoryAssetRepositoryImpl(files, _urls('https://cdn.test'));

      final events = await repository.fetch('s', const [_hall, _river, _bundledOnly]).toList();

      expect(events.first.done, 0);
      expect(events.map((e) => e.done), containsAllInOrder([0, 1, 2, 3]));
      final art = events.last.art!;
      expect(art['main character/hall.webp'], const FileArt('/saved/main character/hall.webp'));
      expect(art['backgrounds/river.webp'], const BundledArt('assets/art/river.webp'));
      expect(art['assets/art/well.webp'], const BundledArt('assets/art/well.webp'));
      expect(files.downloads.single.toString(), 'https://cdn.test/backgrounds/river.webp');
    });

    test('keeps only what the chapter needs', () async {
      final files = _FakeFiles();
      await StoryAssetRepositoryImpl(files, _urls('')).retainOnly('s', const [_hall, _bundledOnly]);
      expect(files.kept, {'main character/hall.webp'});
    });

    test('cancelling stops before the remaining assets', () async {
      final files = _FakeFiles();
      final repository = StoryAssetRepositoryImpl(files, _urls('https://cdn.test'));
      final many = [
        for (var i = 0; i < 40; i++)
          StoryAsset(kind: StoryAssetKind.background, key: '$i', remotePath: 'bg/$i.webp'),
      ];

      final first = Completer<void>();
      late StreamSubscription<AssetFetchProgress> subscription;
      subscription = repository.fetch('s', many).listen((event) {
        if (event.done >= 2 && !first.isCompleted) {
          first.complete();
          subscription.cancel();
        }
      });
      await first.future;
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(files.downloads.length, lessThan(many.length));
    });
  });

  group('PrepareChapter', () {
    const story = Story(id: 's', title: 'S', chapters: [ChapterInfo(number: 1, title: 'One')]);

    test('opens once the first scenes are ready; the rest follows, nearest first', () async {
      final assets = _FakeAssets();
      final prepare = PrepareChapter(_FakeChapters(chain: true), assets);

      final ready = (await prepare(story, 0).toList()).last as ChapterReady;
      final bundle = ready.bundle;

      expect(assets.calls.first.map((a) => a.key), ['a', 'b'], reason: 'the scene and the next');
      expect(bundle.background('a'), isNotNull);
      expect(bundle.background('c'), isNull);
      expect(bundle.backgroundPending('c'), isTrue);

      final landed = <String>[];
      bundle.art.arrivals.listen(landed.add);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(assets.calls.last.map((a) => a.key), ['c', 'd', 'far']);
      expect(bundle.background('c'), const FileArt('/f/stories/s/backgrounds/c.webp'));
      expect(bundle.backgroundPending('c'), isFalse);
      expect(landed, containsAll(['stories/s/backgrounds/c.webp', 'stories/s/backgrounds/d.webp']));
      bundle.art.dispose();
    });

    test('a bookmark opens with its own scene first', () async {
      final assets = _FakeAssets();
      await PrepareChapter(_FakeChapters(chain: true), assets)(story, 0, fromScene: 'c').toList();
      expect(assets.calls.first.map((a) => a.key), ['c', 'd']);
      expect(assets.calls.last.map((a) => a.key), ['far', 'a', 'b'], reason: 'unreachable from c: after');
    });

    test('art that fails to download stops being waited for', () async {
      final downloads = StreamController<AssetFetchProgress>();
      final art = ChapterArt({'a': const FileArt('/a')})..follow(['a', 'b'], downloads.stream);
      expect(art.isPending('a'), isFalse, reason: 'already here');
      expect(art.isPending('b'), isTrue);

      downloads.add(const AssetFetchProgress(1, 1, null, FetchedAsset('b', null)));
      await Future<void>.delayed(Duration.zero);
      expect(art.isPending('b'), isFalse);
      expect(art['b'], isNull);
      art.dispose();
      await downloads.close();
    });

    test('script first, then every image, then a ready bundle', () async {
      final prepare = PrepareChapter(_FakeChapters(), _FakeAssets());

      final events = await prepare(story, 0).toList();

      expect(events.first, isA<PreparingChapter>());
      final progress = events.whereType<PreparingChapter>().map((e) => e.progress).toList();
      expect(progress, orderedEquals([...progress]..sort()));
      final ready = events.last as ChapterReady;
      expect(ready.bundle.background('hall'), const FileArt('/f/stories/s/backgrounds/hall.webp'));
      expect(ready.bundle.script.requiredAssets().map((a) => a.remotePath), [
        'stories/s/backgrounds/hall.webp',
        'stories/s/characters/nene.webp',
      ]);
    });

    test('the main character wears the wardrobe: her outfit comes first, the others follow', () async {
      const dressed = Story(
        id: 's',
        title: 'S',
        chapters: [ChapterInfo(number: 1, title: 'One')],
        wardrobe: Wardrobe(
          character: 'aylin',
          characterName: 'Aylin',
          defaultId: 'knit',
          outfits: [
            Outfit(id: 'knit', name: 'Knit', remotePath: 'stories/s/characters/aylin/knit.webp'),
            Outfit(id: 'coat', name: 'Coat', remotePath: 'stories/s/characters/aylin/coat.webp'),
          ],
        ),
      );
      final assets = _FakeAssets();
      final events = await PrepareChapter(_FakeChapters(), assets)(dressed, 0, outfit: 'coat').toList();
      final bundle = (events.last as ChapterReady).bundle;
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(assets.calls.map((call) => call.map((a) => a.remotePath)), [
        [
          'stories/s/characters/aylin/coat.webp',
          'stories/s/backgrounds/hall.webp',
          'stories/s/characters/nene.webp',
        ],
        ['stories/s/characters/aylin/knit.webp'],
      ], reason: 'no characters/aylin.webp: the wardrobe replaces it');

      final thought = bundle.script.scenes['a']!.steps.whereType<LineStep>().last;
      expect(bundle.figureOf(thought), 'aylin');
      expect(bundle.showsSprite('aylin'), isTrue);
      expect(bundle.sprite('aylin', expression: 'smile'), const FileArt('/f/stories/s/characters/aylin/knit.webp'));
      expect(bundle.sprite('aylin', outfit: 'coat'), const FileArt('/f/stories/s/characters/aylin/coat.webp'));
      expect(bundle.sprite('aylin', outfit: 'gone'), const FileArt('/f/stories/s/characters/aylin/knit.webp'));
      expect(bundle.sprite('nene'), const FileArt('/f/stories/s/characters/nene.webp'));
      expect(bundle.showsSprite('ghost'), isFalse);
    });

    test('a chapter that cannot be loaded ends with the reason', () async {
      final prepare = PrepareChapter(_FakeChapters(fail: true), _FakeAssets());
      final events = await prepare(story, 0).toList();
      expect((events.last as ChapterFailed).message, 'offline');
    });
  });
}

class _FakeChapters implements ChapterRepository {
  final bool fail;

  /// Four scenes in a row (a → b → c → d) and one nothing leads to.
  final bool chain;

  _FakeChapters({this.fail = false, this.chain = false});

  @override
  Future<ChapterScript> load(Story story, int index) async {
    if (fail) throw const ChapterUnavailableException('offline');
    if (chain) {
      return const StoryJsonParser().parseChapter({
        'assets': {'base': 'stories/s'},
        'scenes': {
          'far': {'background': 'far', 'steps': ['Far.']},
          'a': {'background': 'a', 'steps': ['A.', {'goto': 'b'}]},
          'b': {'background': 'b', 'steps': ['B.', {'goto': 'c'}]},
          'c': {'background': 'c', 'steps': ['C.', {'goto': 'd'}]},
          'd': {'background': 'd', 'steps': ['D.']},
        },
        'meta': {'start_scene': 'a'},
      }, storyId: story.id, number: 1);
    }
    return const StoryJsonParser().parseChapter({
      'assets': {'base': 'stories/s'},
      'characters': {'nene': 'Nene', 'ghost': {'show': false}},
      'scenes': {
        'a': {
          'background': 'hall',
          'steps': [
            {'speaker': 'nene', 'text': 'Hello.'},
            {'speaker': 'ghost', 'text': 'Boo.'},
            {'type': 'thought', 'text': 'Who said that?'},
          ],
        },
      },
    }, storyId: story.id, number: 1);
  }
}

class _FakeAssets implements StoryAssetRepository {
  final calls = <List<StoryAsset>>[];

  @override
  Stream<AssetFetchProgress> fetch(String storyId, List<StoryAsset> assets) async* {
    calls.add(assets);
    yield AssetFetchProgress(0, assets.length);
    yield AssetFetchProgress(1, assets.length);
    yield AssetFetchProgress(assets.length, assets.length, {
      for (final a in assets) a.remotePath!: FileArt('/f/${a.remotePath}'),
    });
  }

  @override
  Future<void> retainOnly(String storyId, List<StoryAsset> assets) async {}

  @override
  Future<void> purge(String storyId) async {}

  @override
  Future<Uri?> urlFor(String remotePath) async => null;
}
