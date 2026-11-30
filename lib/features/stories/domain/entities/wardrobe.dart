import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';

/// One look the reader can dress the main character in.
class Outfit extends Equatable {
  final String id;
  final String name;

  /// Full-figure sprite in the asset bucket, e.g.
  /// `stories/x/characters/aylin/burgundy_knit.webp`.
  final String remotePath;

  const Outfit({required this.id, required this.name, required this.remotePath});

  @override
  List<Object?> get props => [id, name, remotePath];
}

/// The outfits a story's main character can wear. The reader picks one
/// before the first chapter; it is drawn in place of the character's own
/// sprite in every chapter (every expression), until the reader changes it.
class Wardrobe extends Equatable {
  /// Id of the character the outfits dress, e.g. `aylin`.
  final String character;

  /// How the story calls that character, e.g. `Aylin`.
  final String characterName;

  /// Never empty.
  final List<Outfit> outfits;

  /// The outfit worn before the reader picks one; the first when null.
  final String? defaultId;

  const Wardrobe({
    required this.character,
    required this.characterName,
    required this.outfits,
    this.defaultId,
  });

  /// The outfit with [id], else the default one: an outfit removed from the
  /// story never leaves the character without clothes.
  Outfit outfit(String? id) =>
      outfits.where((o) => o.id == id).firstOrNull ??
      outfits.where((o) => o.id == defaultId).firstOrNull ??
      outfits.first;

  StoryAsset asset(Outfit outfit) => StoryAsset(
    kind: StoryAssetKind.character,
    key: '$character@${outfit.id}',
    remotePath: outfit.remotePath,
  );

  /// Every outfit's sprite: chapters download them all, so changing clothes
  /// mid-chapter never waits on the network.
  List<StoryAsset> get assets => [for (final outfit in outfits) asset(outfit)];

  @override
  List<Object?> get props => [character, characterName, outfits, defaultId];
}
