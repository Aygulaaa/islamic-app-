import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/status_views.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/presentation/pages/detail_page.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_event.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_state.dart';
import 'package:islamic_app/features/book/presentation/providers/book_block.dart';
import 'package:islamic_app/features/book/presentation/providers/reading_progress_cubit.dart';

class BookView extends StatelessWidget {
  const BookView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<BookBloc>()..add(FetchAllSurahsEvent()),
      child: const _SurahListView(),
    );
  }
}

class _SurahListView extends StatefulWidget {
  const _SurahListView();

  @override
  State<_SurahListView> createState() => _SurahListViewState();
}

class _SurahListViewState extends State<_SurahListView> {
  String _query = '';

  /// Lowercase, letters/digits only, repeated vowels collapsed,
  /// so "al fatiha" matches "Al-Faatiha".
  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]'), '')
      .replaceAllMapped(RegExp(r'([aeiou])\1+'), (m) => m[1]!);

  List<Surah> _filter(List<Surah> surahs) {
    final query = _normalize(_query);
    if (query.isEmpty) return surahs;

    return surahs
        .where(
          (s) =>
              '${s.number}' == query ||
              _normalize(s.englishName).contains(query) ||
              _normalize(s.englishTranslation).contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('THE NOBLE', style: context.text.label),
                    SizedBox(height: 6.h),
                    Text('Quran', style: context.text.display),
                    SizedBox(height: 14.h),
                    const _QuranProgress(),
                    const _ContinueReading(),
                    SizedBox(height: 18.h),
                    CupertinoSearchTextField(
                      placeholder: 'Search by name or number',
                      backgroundColor: context.colors.surface,
                      style: context.text.body,
                      placeholderStyle: context.text.body.copyWith(
                        color: context.colors.inkSoft,
                      ),
                      borderRadius: BorderRadius.circular(14.r),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 12.h,
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ],
                ),
              ),
            ),
            BlocBuilder<BookBloc, BookState>(
              builder: (context, state) {
                if (state is BookErrorState) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorView(
                      onRetry: () =>
                          context.read<BookBloc>().add(FetchAllSurahsEvent()),
                    ),
                  );
                }

                if (state is! SurahsLoadedState) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadingView(),
                  );
                }

                final surahs = _filter(state.surahs);

                if (surahs.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 48.h),
                      child: Text(
                        'No surah matches "$_query"',
                        textAlign: TextAlign.center,
                        style: context.text.caption,
                      ),
                    ),
                  );
                }

                final progress = context.select(
                  (ReadingProgressCubit cubit) => cubit.state.furthest,
                );

                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                  sliver: SliverList.separated(
                    itemCount: surahs.length,
                    separatorBuilder: (_, _) =>
                        Container(height: 1, color: context.colors.line),
                    itemBuilder: (context, index) => SurahTile(
                      surah: surahs[index],
                      progress: progress[surahs[index].number],
                      onTap: () => SurahDetailView.open(context, surahs[index]),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// How much of the whole Quran has been read, as a single quiet line.
class _QuranProgress extends StatelessWidget {
  const _QuranProgress();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BookBloc>().state;
    final progress = context.watch<ReadingProgressCubit>();
    final value = state is SurahsLoadedState ? progress.overall(state.surahs) : 0.0;

    return Semantics(
      label: 'Quran reading progress',
      child: AppProgressBar(value: value, duration: const Duration(milliseconds: 600)),
    );
  }
}

/// The surah read last and the ayah the reader left off at; opens there.
class _ContinueReading extends StatelessWidget {
  const _ContinueReading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<BookBloc>().state;
    final progress = context.watch<ReadingProgressCubit>().state;
    final surah = state is SurahsLoadedState
        ? state.surahs.where((s) => s.number == progress.lastSurah).firstOrNull
        : null;
    if (surah == null) return const SizedBox.shrink();
    final ayah = progress.leftOff[surah.number] ?? 1;

    return Padding(
      padding: EdgeInsets.only(top: 16.h),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        pressedOpacity: 0.75,
        onPressed: () => SurahDetailView.open(context, surah),
        child: Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: colors.sage,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            children: [
              NumberStar(number: surah.number),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CONTINUE READING',
                      style: context.text.label.copyWith(color: colors.accent),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      surah.englishName,
                      style: context.text.body.copyWith(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Ayah $ayah of ${surah.numberOfAyahs}',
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
                  CupertinoIcons.play_fill,
                  size: 16.r,
                  color: colors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SurahTile extends StatelessWidget {
  final Surah surah;
  final VoidCallback onTap;

  /// Furthest point read (0..1); null or 0 hides the line.
  final double? progress;

  const SurahTile({
    super.key,
    required this.surah,
    required this.onTap,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      minimumSize: Size.zero,
      pressedOpacity: 0.55,
      onPressed: onTap,
      child: Row(
        children: [
          NumberStar(number: surah.number),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  surah.englishName,
                  style: context.text.body.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${surah.englishTranslation} · ${surah.numberOfAyahs} verses',
                  style: context.text.caption,
                ),
                if ((progress ?? 0) > 0) ...[
                  SizedBox(height: 7.h),
                  SizedBox(
                    width: 96.w,
                    child: AppProgressBar(value: progress!, height: 3.h),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Text(
            surah.name,
            textDirection: TextDirection.rtl,
            style: context.text.arabic.copyWith(
              fontSize: 19.sp,
              height: 1.4,
              color: context.colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
