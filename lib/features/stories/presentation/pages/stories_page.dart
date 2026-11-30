import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/core/widgets/status_views.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_progress.dart';
import 'package:islamic_app/features/stories/presentation/pages/story_detail_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/stories_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

class StoriesPage extends StatelessWidget {
  const StoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<StoriesCubit>().state;
    final stories = state.stories;
    final progress = context.watch<StoryProgressCubit>().state;

    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // Pull down to get stories published since the app was opened.
            CupertinoSliverRefreshControl(
              onRefresh: context.read<StoriesCubit>().load,
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 32.h),
              sliver: SliverList.list(
                children: [
                  FadeIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('INTERACTIVE', style: context.text.label),
                        SizedBox(height: 6.h),
                        Text('Stories', style: context.text.display),
                        SizedBox(height: 8.h),
                        Text(
                          'Read at your own pace. The choices you make decide '
                          'where each story goes.',
                          style: context.text.caption.copyWith(fontSize: 14.sp),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  if (stories.isEmpty && state.status == StoriesStatus.loading)
                    SizedBox(height: 320.h, child: const LoadingView())
                  else if (stories.isEmpty &&
                      state.status == StoriesStatus.error)
                    ErrorView(onRetry: context.read<StoriesCubit>().load)
                  else ...[
                    for (final (i, story) in stories.indexed)
                      FadeIn(
                        index: i + 1,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 16.h),
                          child: _StoryCard(
                            story: story,
                            progress: switch (progress[story.id]) {
                              final p? when p.fits(story) => p,
                              _ => null,
                            },
                          ),
                        ),
                      ),
                    SizedBox(height: 8.h),
                    Text(
                      'More stories are on the way.',
                      textAlign: TextAlign.center,
                      style: context.text.caption,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  final Story story;
  final StoryProgress? progress;

  const _StoryCard({required this.story, required this.progress});

  String get _status {
    final total = story.chapters.length;
    final p = progress;
    if (p == null) return '$total chapters';
    if (p.isFinished(story)) return 'Finished';
    return 'Chapter ${p.chapter + 1} of $total';
  }

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFFFFFFF);
    final completed =
        (progress?.completedChapters ?? 0) / story.chapters.length;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.8,
      onPressed: () => StoryDetailPage.open(context, story),
      child: Container(
        height: 340.h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28.r)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            StoryCover(story: story),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1],
                  colors: [Color(0x00000000), Color(0xB3000000)],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(22.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x47000000),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      story.genre.toUpperCase(),
                      style: context.text.label.copyWith(color: white),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    story.title,
                    style: context.text.display.copyWith(
                      fontSize: 34.sp,
                      color: white,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    story.tagline,
                    style: context.text.body.copyWith(
                      color: white.withValues(alpha: 0.8),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Text(
                        _status,
                        style: context.text.caption.copyWith(
                          color: white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: AppProgressBar(
                          value: completed,
                          height: 3.h,
                          color: white,
                          trackColor: white.withValues(alpha: 0.25),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
