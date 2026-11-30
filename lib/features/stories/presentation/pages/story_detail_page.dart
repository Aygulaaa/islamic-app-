import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_progress.dart';
import 'package:islamic_app/features/stories/presentation/pages/chapter_loading_page.dart';
import 'package:islamic_app/features/stories/presentation/pages/outfit_picker_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/hanger_icon.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

class StoryDetailPage extends StatelessWidget {
  final Story story;

  const StoryDetailPage({super.key, required this.story});

  static void open(BuildContext context, Story story) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(CupertinoPageRoute(builder: (_) => StoryDetailPage(story: story)));
  }

  void _openChapter(
    BuildContext context,
    int chapter,
    StoryProgress? progress,
  ) {
    // Resume only the chapter the bookmark points at. Either way the story
    // variables carry in from the chapters before it.
    final resume =
        progress != null &&
        progress.chapter == chapter &&
        !progress.isFinished(story);
    final start = progress?.chapterStarts[chapter];
    final entry = resume
        ? ChapterEntry(
            sceneId: progress.sceneId,
            step: progress.step,
            values: progress.values,
            startValues: start,
          )
        : ChapterEntry(values: start);

    // The first time, the reader dresses the main character before reading.
    if (context.read<WardrobeCubit>().hasChosen(story)) {
      ChapterLoadingPage.open(context, story, chapter, entry);
    } else {
      OutfitPickerPage.open(
        context,
        story,
        then: () => ChapterLoadingPage.route(story, chapter, entry),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<StoryProgressCubit>().state[story.id];
    final progress = saved != null && saved.fits(story) ? saved : null;
    final finished = progress?.isFinished(story) ?? false;

    final (label, action) = switch (progress) {
      null => ('Start reading', () => _openChapter(context, 0, null)),
      _ when finished => (
        'Read again',
        () {
          context.read<StoryProgressCubit>().restart(story);
          _openChapter(context, 0, null);
        },
      ),
      final p => (
        'Continue · Chapter ${p.chapter + 1}',
        () => _openChapter(context, p.chapter, p),
      ),
    };

    return CupertinoPageScaffold(
      child: AppBackground(
        child: Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Cover(story: story)),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20.w,
                    0,
                    20.w,
                    32.h + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        '${story.genre} · ${story.chapters.length} chapters'
                            .toUpperCase(),
                        style: context.text.label,
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        story.title,
                        style: context.text.display.copyWith(fontSize: 42.sp),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        story.description,
                        style: context.text.reading.copyWith(
                          color: context.colors.inkSoft,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      AppButton(
                        label: label,
                        icon: CupertinoIcons.arrow_right,
                        onPressed: action,
                      ),
                      SizedBox(height: 36.h),
                      Text('Chapters', style: context.text.title),
                      SizedBox(height: 8.h),
                      for (var i = 0; i < story.chapters.length; i++)
                        _ChapterRow(
                          number: i + 1,
                          title: story.chapters[i].title,
                          completed: i < (progress?.completedChapters ?? 0),
                          current: !finished && i == (progress?.chapter ?? 0),
                          locked: i > (progress?.completedChapters ?? 0),
                          onTap: () => _openChapter(context, i, progress),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 6.h,
              left: 16.w,
              child: _CoverButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Icon(
                  CupertinoIcons.chevron_back,
                  size: 20.r,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
            if (story.wardrobe != null)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 6.h,
                right: 16.w,
                child: _CoverButton(
                  onPressed: () => OutfitPickerPage.open(context, story),
                  child: HangerIcon(size: 21.r, color: const Color(0xFFFFFFFF)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A round, dark glass button on the cover photo.
class _CoverButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Widget child;

  const _CoverButton({required this.onPressed, required this.child});

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        width: 40.r,
        height: 40.r,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0x47000000),
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final Story story;

  const _Cover({required this.story});

  @override
  Widget build(BuildContext context) {
    final background = context.colors.background;

    return SizedBox(
      height: 420.h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          StoryCover(story: story),
          // Melts the cover into the page so the title reads as one piece.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.25, 0.6, 1],
                colors: [
                  const Color(0x40000000),
                  const Color(0x00000000),
                  background.withValues(alpha: 0),
                  background,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  final int number;
  final String title;
  final bool completed;
  final bool current;
  final bool locked;
  final VoidCallback onTap;

  const _ChapterRow({
    required this.number,
    required this.title,
    required this.completed,
    required this.current,
    required this.locked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (status, icon) = locked
        ? ('Finish the previous chapter first', CupertinoIcons.lock)
        : completed
        ? ('Read', CupertinoIcons.checkmark_alt)
        : current
        ? ('Up next', CupertinoIcons.play_fill)
        : ('', CupertinoIcons.play_fill);

    return Opacity(
      opacity: locked ? 0.45 : 1,
      child: CupertinoButton(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        minimumSize: Size.zero,
        onPressed: locked ? null : onTap,
        child: Row(
          children: [
            NumberStar(number: number, size: 38.r),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.text.body.copyWith(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (status.isNotEmpty)
                    Text(
                      status,
                      style: context.text.caption.copyWith(
                        color: current ? colors.accent : colors.inkSoft,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              icon,
              size: 16.r,
              color: completed || current ? colors.accent : colors.inkSoft,
            ),
          ],
        ),
      ),
    );
  }
}
