import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/arch_card.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/status_views.dart';
import 'package:islamic_app/features/book/domain/entity/reading_progress.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_event.dart';
import 'package:islamic_app/features/book/presentation/providers/bloc_state.dart';
import 'package:islamic_app/features/book/presentation/providers/book_block.dart';
import 'package:islamic_app/features/book/presentation/providers/reading_progress_cubit.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

const _bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

class SurahDetailView extends StatelessWidget {
  final Surah surah;

  const SurahDetailView({super.key, required this.surah});

  /// Opens full screen, above the tab bar, for distraction-free reading.
  static void open(BuildContext context, Surah surah) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(CupertinoPageRoute(builder: (_) => SurahDetailView(surah: surah)));
  }

  FetchSurahDetailEvent get _fetchEvent => FetchSurahDetailEvent(
    surahNumber: surah.number,
    translationIdentifier: 'en.sahih',
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<BookBloc>()..add(_fetchEvent),
      child: CupertinoPageScaffold(
        child: AppBackground(
          child: SafeArea(
            bottom: false,
            child: _SurahReader(surah: surah, fetchEvent: _fetchEvent),
          ),
        ),
      ),
    );
  }
}

/// The top bar, the reading progress line under it and the verses. The line
/// shows where the reader is now, over a softer fill for the furthest point
/// they have ever reached in this surah. The surah opens at the ayah the
/// reader left off at.
class _SurahReader extends StatefulWidget {
  final Surah surah;
  final FetchSurahDetailEvent fetchEvent;

  const _SurahReader({required this.surah, required this.fetchEvent});

  @override
  State<_SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<_SurahReader> {
  final _position = ValueNotifier<double>(0);
  final _scroll = ScrollController();
  final _list = ListController();
  late final ReadingProgressCubit _progress = context.read<ReadingProgressCubit>();

  /// Where the reader left off, read before this visit can overwrite it.
  late final int? _leftOff = _progress.state.leftOff[widget.surah.number];

  /// False until the list has been moved to [_leftOff], so the first layout
  /// (still at the top) is not taken for where the reader is.
  bool _resumed = false;

  /// The ayah reading picked up at, shown for a moment with a way back to
  /// the start.
  int _pickedUpAt = 1;
  bool _showPickedUp = false;

  List<Ayah> _ayahs = const [];

  bool _onScroll(ScrollMetrics metrics) {
    // A surah that fits on one screen is read as soon as it is shown.
    final fraction = metrics.maxScrollExtent <= 0
        ? 1.0
        : (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0);
    _position.value = fraction;
    _progress.record(widget.surah.number, fraction);

    final first = _list.isAttached ? _list.visibleRange?.$1 : null;
    if (_resumed && first != null && _ayahs.isNotEmpty) {
      // Item 0 is the surah header; ayahs follow from item 1.
      final ayah = _ayahs[(first - 1).clamp(0, _ayahs.length - 1)];
      _progress.leaveOff(widget.surah.number, ayah.numberInSurah);
    }
    return false;
  }

  /// Moves the freshly shown list to where the reader left off.
  void _resume() {
    if (!mounted || _resumed) return;
    final index = _ayahs.indexWhere((a) => a.numberInSurah == _leftOff);
    // Ayah 1 is the top of the surah anyway.
    if (index > 0 && _list.isAttached && _scroll.hasClients) {
      _list.jumpToItem(index: index + 1, scrollController: _scroll, alignment: 0);
      setState(() {
        _pickedUpAt = _ayahs[index].numberInSurah;
        _showPickedUp = true;
      });
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showPickedUp = false);
      });
    }
    _resumed = true;
  }

  void _startOver() {
    setState(() => _showPickedUp = false);
    _scroll.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _progress.flush();
    _position.dispose();
    _scroll.dispose();
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;

    return Column(
      children: [
        _TopBar(title: surah.englishName),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 6.h),
          child: Semantics(
            label: 'Reading progress',
            child: BlocBuilder<ReadingProgressCubit, ReadingProgress>(
              buildWhen: (a, b) => a.furthest[surah.number] != b.furthest[surah.number],
              builder: (context, saved) => ValueListenableBuilder<double>(
                valueListenable: _position,
                builder: (context, position, _) => AppProgressBar(
                  value: position,
                  secondary: saved.furthest[surah.number] ?? 0,
                  height: 3.h,
                  duration: Duration.zero,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: BlocBuilder<BookBloc, BookState>(
            builder: (context, state) {
              if (state is BookErrorState) {
                return ErrorView(
                  onRetry: () => context.read<BookBloc>().add(widget.fetchEvent),
                );
              }

              if (state is! SurahDetailLoadedState) {
                return const LoadingView();
              }

              final ayahs = _ayahs = state.ayahs;
              if (!_resumed) WidgetsBinding.instance.addPostFrameCallback((_) => _resume());

              return Stack(
                children: [
                  NotificationListener<ScrollMetricsNotification>(
                    onNotification: (notification) => _onScroll(notification.metrics),
                    child: NotificationListener<ScrollUpdateNotification>(
                      onNotification: (notification) => _onScroll(notification.metrics),
                      child: SuperListView.builder(
                        controller: _scroll,
                        listController: _list,
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          20.w,
                          8.h,
                          20.w,
                          40.h + MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: ayahs.length + 1,
                        itemBuilder: (context, index) => index == 0
                            ? Padding(
                                padding: EdgeInsets.only(bottom: 8.h),
                                child: _SurahHeader(surah: surah),
                              )
                            : _AyahItem(ayah: ayahs[index - 1], divider: index > 1),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20.w,
                    right: 20.w,
                    bottom: 16.h + MediaQuery.paddingOf(context).bottom,
                    child: _PickedUpBar(
                      ayah: _pickedUpAt,
                      visible: _showPickedUp,
                      onStartOver: _startOver,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "Picked up at ayah 142 · From the start", for a moment after the surah
/// reopens where the reader left off.
class _PickedUpBar extends StatelessWidget {
  final int ayah;
  final bool visible;
  final VoidCallback onStartOver;

  const _PickedUpBar({required this.ayah, required this.visible, required this.onStartOver});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 0.4),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: Container(
            padding: EdgeInsets.fromLTRB(18.w, 6.h, 6.w, 6.h),
            decoration: BoxDecoration(
              color: colors.ink,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Picked up at ayah $ayah',
                    style: context.text.body.copyWith(color: colors.background),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  minimumSize: Size.zero,
                  onPressed: onStartOver,
                  child: Text(
                    'From the start',
                    style: context.text.body.copyWith(
                      color: colors.isDark ? colors.onAccent : colors.butter,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;

  const _TopBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52.h,
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            onPressed: () => Navigator.of(context).pop(),
            child: Icon(
              CupertinoIcons.chevron_back,
              color: context.colors.ink,
              size: 22.r,
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: context.text.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          // Mirrors the back button so the title stays centred.
          SizedBox(width: 32.w + 22.r),
        ],
      ),
    );
  }
}

class _SurahHeader extends StatelessWidget {
  final Surah surah;

  const _SurahHeader({required this.surah});

  // At-Tawbah has no Bismillah; in Al-Fatiha it is the first ayah.
  bool get _showBismillah => surah.number != 1 && surah.number != 9;

  @override
  Widget build(BuildContext context) {
    final pastels = context.colors.pastels;

    return ArchCard(
      color: pastels[surah.number % pastels.length],
      child: Column(
        children: [
          Text(
            surah.name,
            textDirection: TextDirection.rtl,
            style: context.text.arabic.copyWith(fontSize: 30.sp, height: 1.7),
          ),
          Text(surah.englishTranslation, style: context.text.title),
          SizedBox(height: 6.h),
          Text(
            '${surah.revelationType} · ${surah.numberOfAyahs} verses'
                .toUpperCase(),
            style: context.text.label,
          ),
          if (_showBismillah) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: Container(
                width: 48.w,
                height: 1,
                color: context.colors.ink.withValues(alpha: 0.2),
              ),
            ),
            Text(
              _bismillah,
              textDirection: TextDirection.rtl,
              style: context.text.arabic.copyWith(fontSize: 23.sp, height: 1.8),
            ),
          ],
        ],
      ),
    );
  }
}

class _AyahItem extends StatelessWidget {
  final Ayah ayah;

  /// A hairline above, between one ayah and the next.
  final bool divider;

  const _AyahItem({required this.ayah, required this.divider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 22.h),
      decoration: divider
          ? BoxDecoration(border: Border(top: BorderSide(color: context.colors.line)))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: NumberStar(number: ayah.numberInSurah, size: 34.r),
          ),
          SizedBox(height: 10.h),
          Text(
            ayah.text,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: context.text.arabic,
          ),
          SizedBox(height: 12.h),
          Text(ayah.translation, style: context.text.reading),
        ],
      ),
    );
  }
}
