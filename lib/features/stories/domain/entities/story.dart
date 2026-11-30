import 'package:equatable/equatable.dart';
import 'package:islamic_app/features/stories/domain/entities/wardrobe.dart';

/// A story in the library: what the catalogue knows before any chapter is
/// downloaded. The chapter scripts themselves are fetched one at a time when
/// the reader opens them.
class Story extends Equatable {
  final String id;
  final String title;
  final String tagline;
  final String description;
  final String genre;

  /// Cover image path inside the asset bucket, e.g.
  /// `stories/the_river_remembers/cover.webp`.
  final String? coverPath;

  /// Cover bundled with the app, shown while [coverPath] is missing.
  final String? coverFallback;

  final List<ChapterInfo> chapters;

  /// Outfits for the main character; null when the story has none to pick.
  final Wardrobe? wardrobe;

  const Story({
    required this.id,
    required this.title,
    this.tagline = '',
    this.description = '',
    this.genre = '',
    this.coverPath,
    this.coverFallback,
    required this.chapters,
    this.wardrobe,
  });

  @override
  List<Object?> get props => [
    id,
    title,
    tagline,
    description,
    genre,
    coverPath,
    coverFallback,
    chapters,
    wardrobe,
  ];
}

/// One chapter as the catalogue lists it.
class ChapterInfo extends Equatable {
  /// 1-based chapter number, the key the script is stored under.
  final int number;
  final String title;

  /// Bumped whenever the chapter's script changes, so cached copies refresh.
  final int version;

  /// Optional Lottie animation (bucket path) shown while the chapter loads.
  final String? loaderPath;

  /// Image, GIF or video (bucket path) behind the loading screen; the
  /// story's cover when null.
  final String? backdropPath;

  /// Bundled chapter document, used when the backend has none.
  final String? bundledFile;

  const ChapterInfo({
    required this.number,
    required this.title,
    this.version = 1,
    this.loaderPath,
    this.backdropPath,
    this.bundledFile,
  });

  @override
  List<Object?> get props => [number, title, version, loaderPath, backdropPath, bundledFile];
}
