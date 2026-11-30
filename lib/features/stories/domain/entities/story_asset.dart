import 'package:equatable/equatable.dart';

enum StoryAssetKind { background, character }

/// One file a chapter can show: where it lives in the asset bucket and,
/// optionally, a copy bundled with the app to use when the bucket has none.
class StoryAsset extends Equatable {
  final StoryAssetKind kind;

  /// The key the story uses: a background key, or `character` /
  /// `character:expression` for sprites.
  final String key;

  /// Path inside the bucket, e.g. `stories/x/backgrounds/hall.webp`; null
  /// for art that only ships inside the app.
  final String? remotePath;

  /// Flutter asset path of the bundled copy, e.g. `assets/art/x/hall.webp`.
  final String? bundledPath;

  const StoryAsset({
    required this.kind,
    required this.key,
    this.remotePath,
    this.bundledPath,
  });

  @override
  List<Object?> get props => [kind, key, remotePath, bundledPath];
}

/// Where a chapter's art comes from, as declared in the chapter document's
/// `assets` block. Keys the document doesn't declare follow the convention
/// `<base>/backgrounds/<key>.webp` and `<base>/characters/<id>.webp`.
class AssetCatalog extends Equatable {
  /// Folder inside the bucket every relative path is resolved against.
  final String base;
  final Map<String, StoryAsset> backgrounds;

  /// Character id → expression (`''` = default sprite) → sprite.
  final Map<String, Map<String, StoryAsset>> sprites;

  /// Characters that must never be drawn (no sprite, no stand-in).
  final Set<String> hiddenCharacters;

  const AssetCatalog({
    this.base = '',
    this.backgrounds = const {},
    this.sprites = const {},
    this.hiddenCharacters = const {},
  });

  String _resolve(String path) {
    final clean = path.replaceFirst(RegExp(r'^/+'), '');
    if (base.isEmpty) return clean;
    return '$base/$clean';
  }

  StoryAsset? background(String? key) {
    if (key == null || key.isEmpty) return null;
    return backgrounds[key] ??
        StoryAsset(
          kind: StoryAssetKind.background,
          key: key,
          remotePath: _resolve('backgrounds/$key.webp'),
        );
  }

  /// The sprite for [character] in [expression], falling back to the
  /// character's default sprite; null for hidden characters.
  StoryAsset? sprite(String? character, [String? expression]) {
    if (character == null || character.isEmpty) return null;
    if (hiddenCharacters.contains(character)) return null;
    final declared = sprites[character];
    if (declared != null) {
      return declared[expression ?? ''] ?? declared[''];
    }
    return StoryAsset(
      kind: StoryAssetKind.character,
      key: character,
      remotePath: _resolve('characters/$character.webp'),
    );
  }

  @override
  List<Object?> get props => [base, backgrounds, sprites, hiddenCharacters];
}

/// A ready-to-draw image: a file downloaded to the phone, or a bundled one.
sealed class ArtSource extends Equatable {
  const ArtSource();
}

final class FileArt extends ArtSource {
  final String path;

  const FileArt(this.path);

  @override
  List<Object?> get props => [path];
}

final class BundledArt extends ArtSource {
  final String assetPath;

  const BundledArt(this.assetPath);

  @override
  List<Object?> get props => [assetPath];
}
