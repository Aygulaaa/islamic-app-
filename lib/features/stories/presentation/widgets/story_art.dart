import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart';

/// Story art from the phone: a downloaded file or a bundled asset, decoded
/// at the size it is shown (a full-screen photo at full resolution takes
/// ~12 MB of memory). Shows [fallback] when there is nothing to draw.
class StoryArtImage extends StatelessWidget {
  final ArtSource? source;
  final Widget fallback;
  final BoxFit fit;
  final Alignment alignment;

  const StoryArtImage({
    super.key,
    required this.source,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  static int? _decodeWidth(BuildContext context, double width) =>
      width.isFinite ? (width * MediaQuery.devicePixelRatioOf(context)).round() : null;

  /// What [StoryArtImage] decodes for [source] drawn [width] wide.
  static ImageProvider provider(BuildContext context, ArtSource source, double width) {
    final ImageProvider image = switch (source) {
      FileArt(:final path) => FileImage(File(path)),
      BundledArt(:final assetPath) => AssetImage(assetPath),
    };
    return ResizeImage.resizeIfNeeded(_decodeWidth(context, width), null, image);
  }

  /// Decodes [source] ahead of time, so it shows at once when its scene
  /// comes (a full-screen PNG takes a moment to decode).
  static Future<void> precache(BuildContext context, ArtSource source, double width) =>
      precacheImage(provider(context, source, width), context, onError: (_, _) {});

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    if (source == null) return fallback;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Image(
          image: provider(context, source, constraints.maxWidth),
          fit: fit,
          alignment: alignment,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallback,
        );
      },
    );
  }
}

/// A story's cover: from the asset bucket when it has one, else the copy
/// bundled with the app, else the pastel stand-in.
class StoryCover extends StatelessWidget {
  final Story story;
  final BoxFit fit;

  const StoryCover({super.key, required this.story, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final bundled = story.coverFallback == null
        ? StoryArtFallback(story: story)
        : StoryArtImage(
            source: BundledArt(story.coverFallback!),
            fallback: StoryArtFallback(story: story),
            fit: fit,
          );
    final path = story.coverPath;
    if (path == null) return bundled;

    return FutureBuilder<Uri?>(
      future: sl<ResolveAssetUrl>()(path),
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (url == null) return bundled;
        return LayoutBuilder(
          builder: (context, constraints) => CachedNetworkImage(
            imageUrl: url.toString(),
            // A private bucket's URL changes with each token; the path doesn't.
            cacheKey: path,
            memCacheWidth: StoryArtImage._decodeWidth(context, constraints.maxWidth),
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 400),
            placeholder: (_, _) => bundled,
            errorWidget: (_, _, _) => bundled,
          ),
        );
      },
    );
  }
}

/// Each story gets a stable pastel from the palette.
Color storyTint(BuildContext context, Story story) {
  final pastels = context.colors.pastels;
  return pastels[story.id.codeUnits.fold(0, (a, b) => a + b) % pastels.length];
}

/// Shown in place of story art that isn't uploaded (or is loading).
class StoryArtFallback extends StatelessWidget {
  final Story story;

  const StoryArtFallback({super.key, required this.story});

  @override
  Widget build(BuildContext context) {
    final tint = storyTint(context, story);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint, Color.lerp(tint, context.colors.background, 0.5)!],
        ),
      ),
      child: Center(
        child: EightPointStar(
          size: 220.r,
          strokeWidth: 1.5,
          color: context.colors.ink.withValues(alpha: 0.1),
          child: Icon(
            CupertinoIcons.moon_stars,
            size: 40.r,
            color: context.colors.ink.withValues(alpha: 0.18),
          ),
        ),
      ),
    );
  }
}
