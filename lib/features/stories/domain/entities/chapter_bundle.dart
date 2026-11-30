import 'package:islamic_app/features/stories/domain/entities/chapter_art.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

/// A chapter ready to read: its script plus the images it shows, on the
/// phone (or bundled). The opening scenes' art is there from the start; the
/// rest arrives in [art] while the reader reads, nearest scenes first.
class ChapterBundle {
  final Story story;

  /// Position of the chapter in [Story.chapters] (0-based).
  final int chapterIndex;
  final ChapterScript script;

  /// Remote or bundled path of each asset → what to draw for it. Assets that
  /// could not be fetched are missing; the reader shows its stand-in.
  final ChapterArt art;

  const ChapterBundle({
    required this.story,
    required this.chapterIndex,
    required this.script,
    required this.art,
  });

  bool get hasNextChapter => chapterIndex + 1 < story.chapters.length;

  ArtSource? artFor(StoryAsset? asset) {
    if (asset == null) return null;
    return art[asset.remotePath ?? asset.bundledPath];
  }

  ArtSource? background(String? key) => artFor(script.assets.background(key));

  /// True while the background [key] is still on its way to the phone.
  bool backgroundPending(String? key) {
    final asset = script.assets.background(key);
    return asset != null && art.isPending(asset.remotePath ?? asset.bundledPath);
  }

  /// What moves in the background [key]: lamps, rain, mist; null for none.
  LivingScenery? living(String? key) => key == null ? null : script.living[key];

  /// The character drawn for [step]: the speaker of dialogue; for a
  /// thought, the main character (the chapter's protagonist, else the one
  /// the wardrobe dresses); nobody for narration.
  String? figureOf(LineStep step) =>
      step.kind == LineKind.thought ? protagonist : script.figureOf(step);

  /// The main character: the chapter's protagonist, else the one the
  /// wardrobe dresses. She stands on the left of the stage.
  String? get protagonist => script.protagonist ?? story.wardrobe?.character;

  /// True for the character the story's wardrobe dresses.
  bool isDressed(String? character) =>
      character != null && character == story.wardrobe?.character;

  /// [character]'s sprite in [expression]; the main character wears
  /// [outfit] (an outfit id; the wardrobe's default when null) whatever
  /// the expression.
  ArtSource? sprite(String? character, {String? expression, String? outfit}) {
    final wardrobe = story.wardrobe;
    if (wardrobe != null && isDressed(character)) {
      return artFor(wardrobe.asset(wardrobe.outfit(outfit)));
    }
    return artFor(script.assets.sprite(character, expression));
  }

  /// True while [character]'s sprite is still on its way to the phone.
  bool spritePending(String? character, {String? expression, String? outfit}) {
    final wardrobe = story.wardrobe;
    final asset = wardrobe != null && isDressed(character)
        ? wardrobe.asset(wardrobe.outfit(outfit))
        : script.assets.sprite(character, expression);
    return asset != null && art.isPending(asset.remotePath ?? asset.bundledPath);
  }

  /// False for characters the story says must never be drawn.
  bool showsSprite(String? character) =>
      isDressed(character) || (character != null && script.assets.sprite(character) != null);
}
