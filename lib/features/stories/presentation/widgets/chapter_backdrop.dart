import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart';
import 'package:video_player/video_player.dart';

/// Full-screen media behind the chapter loading screen: an image, an animated
/// GIF, or a video (`.mp4`, `.mov`, `.webm`, played muted and looping), picked
/// by the file's extension. Swapping the art for a GIF or a video later is a
/// matter of uploading the file and changing [path]; no code changes.
///
/// [path] is a bucket path (or a full URL). The media fades in once it has
/// loaded; until then, or if it fails, whatever is underneath shows through.
class ChapterBackdrop extends StatelessWidget {
  final String? path;

  const ChapterBackdrop({super.key, required this.path});

  static const _videoExtensions = {'.mp4', '.m4v', '.mov', '.webm', '.mkv'};

  static bool isVideo(String path) {
    final clean = path.split('?').first.toLowerCase();
    return _videoExtensions.any(clean.endsWith);
  }

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    if (path == null || path.isEmpty) return const SizedBox.expand();

    return FutureBuilder<Uri?>(
      future: sl<ResolveAssetUrl>()(path),
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (url == null) return const SizedBox.expand();
        return isVideo(path) ? _VideoBackdrop(url: url) : _ImageBackdrop(url: url, path: path);
      },
    );
  }
}

class _ImageBackdrop extends StatelessWidget {
  final Uri url;

  /// Cache key: a private bucket's URL changes with each token; the path doesn't.
  final String path;

  const _ImageBackdrop({required this.url, required this.path});

  static const _fadeIn = Duration(milliseconds: 700);

  @override
  Widget build(BuildContext context) {
    if (url.isScheme('file')) {
      return Image.file(
        File(url.toFilePath()),
        fit: BoxFit.cover,
        frameBuilder: (_, child, frame, _) => AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: _fadeIn,
          child: child,
        ),
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => CachedNetworkImage(
        imageUrl: url.toString(),
        cacheKey: path,
        fit: BoxFit.cover,
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        memCacheWidth: (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
        fadeInDuration: _fadeIn,
        placeholder: (_, _) => const SizedBox.expand(),
        errorWidget: (_, _, _) => const SizedBox.expand(),
      ),
    );
  }
}

class _VideoBackdrop extends StatefulWidget {
  final Uri url;

  const _VideoBackdrop({required this.url});

  @override
  State<_VideoBackdrop> createState() => _VideoBackdropState();
}

class _VideoBackdropState extends State<_VideoBackdrop> {
  late final VideoPlayerController _controller = widget.url.isScheme('file')
      ? VideoPlayerController.file(File(widget.url.toFilePath()), videoPlayerOptions: _options)
      : VideoPlayerController.networkUrl(widget.url, videoPlayerOptions: _options);

  /// Never interrupts the reader's own music or podcast.
  static final _options = VideoPlayerOptions(mixWithOthers: true);

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      await _controller.setVolume(0);
      await _controller.setLooping(true);
      if (!mounted) return;
      // With reduced motion the first frame stands still.
      if (!MediaQuery.disableAnimationsOf(context)) await _controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Loading backdrop video unavailable: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _controller.value.size;
    return AnimatedOpacity(
      opacity: _ready ? 1 : 0,
      duration: const Duration(milliseconds: 700),
      child: _ready && !size.isEmpty
          ? FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: size.width, height: size.height, child: VideoPlayer(_controller)),
            )
          : const SizedBox.expand(),
    );
  }
}
