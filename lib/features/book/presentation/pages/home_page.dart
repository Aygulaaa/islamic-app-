import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/theme/theme_cubit.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/arch_card.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/core/widgets/status_views.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_state.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/presentation/pages/detail_page.dart';
import 'package:islamic_app/features/book/presentation/providers/home_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/pages/qibla_page.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_home_card.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_home_card.dart';
import 'package:islamic_app/features/stories/presentation/pages/chapter_loading_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/stories_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HomeCubit>()..load(),
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 36.h),
            children: [
              const FadeIn(child: _Header()),
              SizedBox(height: 26.h),
              const FadeIn(index: 1, child: PrayerHomeCard()),
              SizedBox(height: 14.h),
              FadeIn(
                index: 2,
                child: BlocBuilder<HomeCubit, HomeState>(
                  builder: (context, state) => switch (state.status) {
                    HomeStatus.loading => SizedBox(
                      height: 320.h,
                      child: LoadingView(),
                    ),
                    HomeStatus.error => ErrorView(
                      onRetry: () => context.read<HomeCubit>().load(),
                    ),
                    HomeStatus.loaded => _VerseCard(
                      verse: state.verse!,
                      onTap: () =>
                          SurahDetailView.open(context, state.verseSurah!),
                    ),
                  },
                ),
              ),
              SizedBox(height: 14.h),
              const FadeIn(index: 3, child: _StoryBanner()),
              SizedBox(height: 14.h),
              const FadeIn(index: 4, child: QadaHomeCard()),
              SizedBox(height: 34.h),
              FadeIn(
                index: 5,
                child: BlocBuilder<HomeCubit, HomeState>(
                  builder: (context, state) => state.todaysSurahs.isEmpty
                      ? const SizedBox.shrink()
                      : _TodaysSurahs(surahs: state.todaysSurahs),
                ),
              ),
              const FadeIn(index: 6, child: _DhikrCard()),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = DateTime.now();
    final authState = context.watch<AuthCubit>().state;
    final name = authState is AuthAuthenticated ? authState.user.name : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_weekdays[now.weekday - 1]}, ${now.day} '
                        '${_months[now.month - 1]}'
                    .toUpperCase(),
                style: context.text.label,
              ),
              SizedBox(height: 8.h),
              Text('Assalamu alaikum', style: context.text.display),
              if (name.isNotEmpty)
                Text(
                  name,
                  style: context.text.title.copyWith(color: colors.inkSoft),
                ),
            ],
          ),
        ),
        _HeaderButton(
          icon: CupertinoIcons.compass,
          semanticLabel: 'Qibla compass',
          onPressed: () => QiblaPage.open(context),
        ),
        SizedBox(width: 10.w),
        _HeaderButton(
          icon: colors.isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon,
          semanticLabel: colors.isDark ? 'Day theme' : 'Night theme',
          onPressed: () => context.read<ThemeCubit>().toggle(),
        ),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;

  const _HeaderButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        child: Container(
          width: 42.r,
          height: 42.r,
          decoration: BoxDecoration(
            color: colors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: colors.line),
          ),
          child: Icon(icon, size: 19.r, color: colors.ink),
        ),
      ),
    );
  }
}

class _VerseCard extends StatelessWidget {
  final Verse verse;
  final VoidCallback onTap;

  const _VerseCard({required this.verse, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.75,
      onPressed: onTap,
      child: ArchCard(
        color: colors.sage,
        child: Column(
          children: [
            Text(
              'VERSE OF THE DAY',
              style: context.text.label.copyWith(color: colors.accent),
            ),
            SizedBox(height: 14.h),
            Text(
              verse.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: context.text.arabic.copyWith(fontSize: 25.sp),
            ),
            SizedBox(height: 12.h),
            Text(
              verse.translation,
              textAlign: TextAlign.center,
              style: context.text.reading,
            ),
            SizedBox(height: 16.h),
            Text(
              '${verse.surahEnglishName} · ${verse.reference}',
              style: context.text.caption,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Continue reading" when a story is in progress, otherwise an invitation
/// to the Stories tab.
class _StoryBanner extends StatelessWidget {
  const _StoryBanner();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final stories = context.watch<StoriesCubit>().state.stories;
    final progress = context.watch<StoryProgressCubit>().state;
    final inProgress = stories.where((s) {
      final p = progress[s.id];
      return p != null && p.fits(s) && !p.isFinished(s);
    }).firstOrNull;
    final bookmark = inProgress == null ? null : progress[inProgress.id]!;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.75,
      onPressed: inProgress == null
          ? () => context.go('/stories')
          : () => ChapterLoadingPage.open(
              context,
              inProgress,
              bookmark!.chapter,
              ChapterEntry(
                sceneId: bookmark.sceneId,
                step: bookmark.step,
                values: bookmark.values,
              ),
            ),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: colors.blush,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: SizedBox(
                width: 64.r,
                height: 84.r,
                child: inProgress == null
                    ? ColoredBox(
                        color: colors.surface.withValues(alpha: 0.5),
                        child: Icon(
                          CupertinoIcons.moon_stars,
                          color: colors.rose,
                          size: 26.r,
                        ),
                      )
                    : StoryCover(story: inProgress),
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inProgress == null ? 'STORIES' : 'CONTINUE READING',
                    style: context.text.label.copyWith(color: colors.rose),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    inProgress?.title ?? 'Step into a story',
                    style: context.text.title,
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    inProgress == null
                        ? 'Interactive tales where your choices shape the path.'
                        : 'Chapter ${bookmark!.chapter + 1} · '
                              '${inProgress.chapters[bookmark.chapter].title}',
                    style: context.text.caption,
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                inProgress == null
                    ? CupertinoIcons.arrow_right
                    : CupertinoIcons.play_fill,
                size: 16.r,
                color: colors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodaysSurahs extends StatelessWidget {
  final List<Surah> surahs;

  const _TodaysSurahs({required this.surahs});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tints = [colors.sky, colors.lavender, colors.butter];

    return Padding(
      padding: EdgeInsets.only(bottom: 34.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text("Today's surahs", style: context.text.title),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                onPressed: () => context.go('/book'),
                child: Text(
                  'See all',
                  style: context.text.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          for (var i = 0; i < surahs.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                pressedOpacity: 0.7,
                onPressed: () => SurahDetailView.open(context, surahs[i]),
                child: Container(
                  padding: EdgeInsets.all(16.r),
                  decoration: BoxDecoration(
                    color: tints[i % tints.length],
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    children: [
                      NumberStar(number: surahs[i].number),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              surahs[i].englishName,
                              style: context.text.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${surahs[i].englishTranslation} · '
                              '${surahs[i].numberOfAyahs} verses',
                              style: context.text.caption,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        surahs[i].name,
                        textDirection: TextDirection.rtl,
                        style: context.text.arabic.copyWith(
                          fontSize: 19.sp,
                          height: 1.4,
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tasbih after prayer: 33 × SubhanAllah, 33 × Alhamdulillah, 34 × Allahu Akbar.
class _DhikrCard extends StatefulWidget {
  const _DhikrCard();

  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  static const _phrases = [
    (
      arabic: 'سُبْحَانَ ٱللَّهِ',
      latin: 'SubhanAllah',
      meaning: 'Glory be to Allah',
      target: 33,
    ),
    (
      arabic: 'ٱلْحَمْدُ لِلَّهِ',
      latin: 'Alhamdulillah',
      meaning: 'All praise is for Allah',
      target: 33,
    ),
    (
      arabic: 'ٱللَّهُ أَكْبَرُ',
      latin: 'Allahu Akbar',
      meaning: 'Allah is the Greatest',
      target: 34,
    ),
  ];

  int _phrase = 0;
  int _count = 0;

  void _tap() {
    setState(() {
      _count++;
      if (_count == _phrases[_phrase].target) {
        HapticFeedback.mediumImpact();
        _count = 0;
        _phrase = (_phrase + 1) % _phrases.length;
      } else {
        HapticFeedback.selectionClick();
      }
    });
  }

  void _reset() => setState(() {
    _count = 0;
    _phrase = 0;
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final phrase = _phrases[_phrase];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onLongPress: _reset,
      child: Container(
        padding: EdgeInsets.fromLTRB(22.w, 20.h, 22.w, 18.h),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text('DHIKR', style: context.text.label)),
                Text(
                  '$_count / ${phrase.target}',
                  style: context.text.caption.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            EightPointStar(
              size: 156.r,
              strokeWidth: 1.5,
              color: colors.accent.withValues(alpha: 0.35),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  key: ValueKey(_phrase),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phrase.arabic,
                      textDirection: TextDirection.rtl,
                      style: context.text.arabic.copyWith(
                        fontSize: 25.sp,
                        height: 1.6,
                      ),
                    ),
                    Text(
                      phrase.latin,
                      style: context.text.title.copyWith(fontSize: 19.sp),
                    ),
                  ],
                ),
              ),
            ),
            Text(phrase.meaning, style: context.text.caption),
            SizedBox(height: 14.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(2.r),
              child: Container(
                height: 4.h,
                color: colors.line,
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 200),
                  widthFactor: _count / phrase.target,
                  child: Container(color: colors.accent),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              'Tap to count · hold to reset',
              style: context.text.caption.copyWith(fontSize: 11.sp),
            ),
          ],
        ),
      ),
    );
  }
}
