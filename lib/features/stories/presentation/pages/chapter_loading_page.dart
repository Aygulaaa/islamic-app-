import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/usecases/prepare_chapter.dart';
import 'package:islamic_app/features/stories/presentation/pages/story_reader_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/chapter_loader_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/ambient_particles.dart';
import 'package:islamic_app/features/stories/presentation/widgets/chapter_backdrop.dart';
import 'package:islamic_app/features/stories/presentation/widgets/star_loader.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

/// Where the reader should open a chapter.
class ChapterEntry {
  /// Scene to open at; null for the chapter's start scene.
  final String? sceneId;
  final int step;

  /// Story variables carried over from the bookmark or earlier chapters.
  final Map<String, dynamic>? values;

  /// The variables the chapter began with, for replaying it; defaults to
  /// [values] when the chapter opens at its start.
  final Map<String, dynamic>? startValues;

  const ChapterEntry({this.sceneId, this.step = 0, this.values, this.startValues});
}

/// Gets a chapter ready before the reader opens: downloads its script and
/// the art of its first scenes behind the star spinner, then hands over to
/// the reader while the rest downloads behind it. The X backs out at any
/// time and stops the downloads.
class ChapterLoadingPage extends StatelessWidget {
  final Story story;
  final int chapterIndex;
  final ChapterEntry entry;

  const ChapterLoadingPage({
    super.key,
    required this.story,
    required this.chapterIndex,
    this.entry = const ChapterEntry(),
  });

  static Route<void> route(
    Story story,
    int chapterIndex, [
    ChapterEntry entry = const ChapterEntry(),
  ]) => CupertinoPageRoute(
    fullscreenDialog: true,
    builder: (_) => ChapterLoadingPage(
      story: story,
      chapterIndex: chapterIndex,
      entry: entry,
    ),
  );

  static void open(
    BuildContext context,
    Story story,
    int chapterIndex, [
    ChapterEntry entry = const ChapterEntry(),
  ]) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(route(story, chapterIndex, entry));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<ChapterLoaderCubit>()
        ..start(
          story,
          chapterIndex,
          fromScene: entry.sceneId,
          outfit: context.read<WardrobeCubit>().outfitFor(story)?.id,
        ),
      child: _ChapterLoadingView(
        story: story,
        chapterIndex: chapterIndex,
        entry: entry,
      ),
    );
  }
}

class _ChapterLoadingView extends StatefulWidget {
  final Story story;
  final int chapterIndex;
  final ChapterEntry entry;

  const _ChapterLoadingView({
    required this.story,
    required this.chapterIndex,
    required this.entry,
  });

  @override
  State<_ChapterLoadingView> createState() => _ChapterLoadingViewState();
}

class _ChapterLoadingViewState extends State<_ChapterLoadingView> {
  /// The spinner stays at least this long, so a chapter already on the
  /// phone doesn't flash the screen.
  static const _minimumShown = Duration(milliseconds: 900);
  final _shown = Stopwatch()..start();

  Future<void> _openReader(ChapterLoaderState state) async {
    // The first picture decoded before the reader fades in, so it never
    // opens on a blank frame.
    final bundle = state.bundle!;
    final script = bundle.script;
    final scene = script.scenes[widget.entry.sceneId ?? script.startSceneId];
    final first = bundle.background(scene == null ? script.background : script.backgroundOf(scene));
    if (first != null) {
      await StoryArtImage.precache(context, first, MediaQuery.sizeOf(context).width);
    }
    final left = _minimumShown - _shown.elapsed;
    if (left > Duration.zero) await Future.delayed(left);
    if (!mounted) {
      // Closed before the reader opened: stop the downloads behind it.
      state.bundle!.art.dispose();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) =>
            StoryReaderPage(bundle: state.bundle!, entry: widget.entry),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chapter = widget.story.chapters[widget.chapterIndex];

    return CupertinoPageScaffold(
      child: AppBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The chapter's art (an image, a GIF or a video) with light in
            // the air, while everything downloads.
            ChapterBackdrop(
              path: chapter.backdropPath ?? widget.story.coverPath,
            ),
            // Fades the art into the page colour where the text sits.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.3, 0.58, 0.8],
                    colors: [
                      colors.background.withValues(alpha: 0.25),
                      colors.background.withValues(alpha: 0),
                      colors.background.withValues(alpha: 0.7),
                      colors.background,
                    ],
                  ),
                ),
              ),
            ),
            const AmbientParticles(ambience: Ambience.dream),
            SafeArea(
              child: BlocConsumer<ChapterLoaderCubit, ChapterLoaderState>(
                listenWhen: (previous, current) =>
                    previous.bundle == null && current.bundle != null,
                listener: (_, state) => _openReader(state),
                builder: (context, state) => Stack(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(0, 6.h, 16.w, 0),
                        child: _CloseButton(
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(40.w, 0, 40.w, 40.h),
                        child: _LoadingDetails(
                          state: state,
                          chapter: chapter,
                          storyTitle: widget.story.title,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _status(ChapterLoaderState state) {
    if (state.bundle != null) return 'Bismillah';
    return switch (state.stage) {
      ChapterStage.script => 'Opening the chapter…',
      ChapterStage.art when state.progress > 0.8 => 'Almost there…',
      ChapterStage.art => 'Painting the scenes…',
    };
  }
}

/// The spinner, the chapter's name and the progress line, at the bottom of
/// the screen under the art.
class _LoadingDetails extends StatelessWidget {
  final ChapterLoaderState state;
  final ChapterInfo chapter;
  final String storyTitle;

  const _LoadingDetails({
    required this.state,
    required this.chapter,
    required this.storyTitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failed = state.error != null;
    final status = _ChapterLoadingViewState._status(state);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: failed
              ? Icon(
                  CupertinoIcons.wifi_slash,
                  key: const ValueKey('failed'),
                  size: 34.r,
                  color: colors.inkSoft,
                )
              : StarLoader(size: 124.r, remotePath: chapter.loaderPath),
        ),
        SizedBox(height: 18.h),
        Text(
          'CHAPTER ${chapter.number}',
          style: context.text.label.copyWith(color: colors.accent),
        ),
        SizedBox(height: 6.h),
        Text(
          chapter.title,
          textAlign: TextAlign.center,
          style: context.text.display.copyWith(fontSize: 32.sp),
        ),
        SizedBox(height: 4.h),
        Text(
          storyTitle,
          textAlign: TextAlign.center,
          style: context.text.caption,
        ),
        SizedBox(height: 26.h),
        if (failed) ...[
          Text(
            state.error!,
            textAlign: TextAlign.center,
            style: context.text.caption,
          ),
          SizedBox(height: 18.h),
          AppButton(
            label: 'Try again',
            icon: CupertinoIcons.arrow_clockwise,
            onPressed: context.read<ChapterLoaderCubit>().retry,
          ),
        ] else ...[
          SizedBox(
            width: 180.w,
            child: AppProgressBar(
              value: state.progress,
              duration: const Duration(milliseconds: 260),
            ),
          ),
          SizedBox(height: 12.h),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              status,
              key: ValueKey(status),
              style: context.text.caption,
            ),
          ),
        ],
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.line),
        ),
        child: Icon(CupertinoIcons.xmark, size: 17.r, color: colors.ink),
      ),
    );
  }
}
