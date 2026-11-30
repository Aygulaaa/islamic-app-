import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/arch_card.dart';
import 'package:islamic_app/core/widgets/circle_icon_button.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/core/widgets/status_views.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/prayer_times/presentation/pages/qibla_page.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_clock.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_style.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

/// Lining, equal-width digits, so times line up and a 1 doesn't look like an I.
const _figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

/// Today's five prayers, each with the time it begins and the time it must
/// be prayed by, a bell per prayer for its notification, and how the times
/// are worked out.
class PrayerTimesPage extends StatelessWidget {
  const PrayerTimesPage({super.key});

  static void open(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(builder: (_) => const PrayerTimesPage()),
    );
  }

  void _pickMethod(BuildContext context, PrayerMethod current) {
    final cubit = context.read<PrayerTimesCubit>();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: const Text('Calculation method'),
        message: const Text(
          'Sets how early Fajr and how late Isha fall. Choose the one your '
          'local mosque follows.',
        ),
        actions: [
          for (final method in PrayerMethod.values)
            CupertinoActionSheetAction(
              isDefaultAction: method == current,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                cubit.setMethod(method);
              },
              child: Text(method.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final h24 = MediaQuery.alwaysUse24HourFormatOf(context);

    return CupertinoPageScaffold(
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
            builder: (context, state) {
              final cubit = context.read<PrayerTimesCubit>();
              final settings = state.settings;
              final today = state.today;
              final current = state.current;

              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  6.h,
                  20.w,
                  32.h + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CircleIconButton(
                      icon: CupertinoIcons.chevron_back,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  FadeIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TODAY', style: context.text.label),
                        SizedBox(height: 6.h),
                        Text('Prayer times', style: context.text.display),
                        SizedBox(height: 8.h),
                        Text(
                          'When each prayer begins, and the time it should be '
                          'prayed by.',
                          style: context.text.caption.copyWith(fontSize: 14.sp),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 22.h),
                  if (today == null)
                    SizedBox(height: 240.h, child: const LoadingView())
                  else ...[
                    FadeIn(index: 1, child: _NowCard(state: state, h24: h24)),
                    SizedBox(height: 10.h),
                    FadeIn(
                      index: 2,
                      child: _SettingRow(
                        icon: CupertinoIcons.compass,
                        title: 'Qibla compass',
                        subtitle: 'Find the direction of the Kaaba',
                        onTap: () => QiblaPage.open(context),
                        trailing: Icon(CupertinoIcons.chevron_right, size: 16.r, color: colors.inkSoft),
                      ),
                    ),
                    SizedBox(height: 28.h),
                    FadeIn(index: 2, child: Text('Today', style: context.text.title)),
                    SizedBox(height: 12.h),
                    for (final (i, window) in today.windows.indexed)
                      FadeIn(
                        index: i + 3,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: _PrayerRow(
                            window: window,
                            h24: h24,
                            isNow: window == current,
                            isOver: !window.end.isAfter(state.now),
                            reminder: settings.remindsOf(window.prayer),
                            onReminder: settings.reminders
                                ? () {
                                    HapticFeedback.selectionClick();
                                    cubit.toggleReminder(window.prayer);
                                  }
                                : null,
                          ),
                        ),
                      ),
                  ],
                  SizedBox(height: 18.h),
                  Text('Settings', style: context.text.title),
                  SizedBox(height: 12.h),
                  _SettingRow(
                    icon: CupertinoIcons.bell,
                    title: 'Prayer reminders',
                    subtitle: state.remindersBlocked && !settings.reminders
                        ? 'Notifications are off for this app. Tap to open Settings.'
                        : 'A notification as each prayer begins',
                    onTap: state.remindersBlocked && !settings.reminders
                        ? cubit.openReminderSettings
                        : null,
                    trailing: CupertinoSwitch(
                      value: settings.reminders,
                      activeTrackColor: colors.accent,
                      onChanged: cubit.setReminders,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  _SettingRow(
                    icon: CupertinoIcons.sun_haze,
                    title: 'Asr time',
                    subtitle: settings.hanafiAsr
                        ? 'Hanafi: shadow twice its length'
                        : "Shafi'i, Maliki, Hanbali: shadow its length",
                    trailing: CupertinoSlidingSegmentedControl<bool>(
                      groupValue: settings.hanafiAsr,
                      onValueChanged: (value) {
                        if (value != null) cubit.setHanafiAsr(value);
                      },
                      children: {
                        true: Text('Hanafi', style: context.text.caption.copyWith(color: colors.ink)),
                        false: Text('Standard', style: context.text.caption.copyWith(color: colors.ink)),
                      },
                    ),
                  ),
                  SizedBox(height: 10.h),
                  _SettingRow(
                    icon: CupertinoIcons.globe,
                    title: 'Calculation',
                    subtitle: settings.method.label,
                    onTap: () => _pickMethod(context, settings.method),
                    trailing: Icon(CupertinoIcons.chevron_right, size: 16.r, color: colors.inkSoft),
                  ),
                  SizedBox(height: 22.h),
                  AppButton(
                    label: 'Update my location',
                    icon: CupertinoIcons.location,
                    filled: false,
                    loading: state.locating,
                    onPressed: cubit.askForLocation,
                  ),
                  if (state.problem != null) ...[
                    SizedBox(height: 10.h),
                    Text(
                      locationProblemText(state.problem!),
                      textAlign: TextAlign.center,
                      style: context.text.caption.copyWith(color: colors.rose),
                    ),
                  ],
                  SizedBox(height: 14.h),
                  Text(
                    'Times are worked out on your phone from where you are. '
                    'If they differ from your local mosque, try another '
                    'calculation method.',
                    textAlign: TextAlign.center,
                    style: context.text.caption.copyWith(fontSize: 12.sp),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The prayer due now and the time left to pray it, or the next one when
/// none is due.
class _NowCard extends StatelessWidget {
  final PrayerTimesState state;
  final bool h24;

  const _NowCard({required this.state, required this.h24});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = state.current;
    final shown = current ?? state.next;
    if (shown == null) return const SizedBox.shrink();

    return ArchCard(
      color: shown.prayer.tint(colors),
      child: Column(
        children: [
          Text(
            current != null ? '${current.prayer.label} time'.toUpperCase() : 'NEXT PRAYER',
            style: context.text.label.copyWith(color: colors.accent),
          ),
          SizedBox(height: 6.h),
          Text(
            shown.prayer.arabic,
            textDirection: TextDirection.rtl,
            style: context.text.arabic.copyWith(fontSize: 32.sp, height: 1.6),
          ),
          Text(
            current != null
                ? 'Pray before ${formatClock(current.end, h24: h24)}'
                : '${shown.prayer.label} at ${formatClock(shown.start, h24: h24)}',
            style: context.text.title.copyWith(fontFeatures: _figures),
          ),
          SizedBox(height: 4.h),
          Text(
            current != null
                ? '${formatSpan(current.end.difference(state.now))} left · '
                      '${_endsWhen(current.prayer)}'
                : 'Begins in ${formatSpan(shown.start.difference(state.now))}',
            textAlign: TextAlign.center,
            style: context.text.caption,
          ),
          if (current != null) ...[
            SizedBox(height: 18.h),
            AppProgressBar(
              value: current.elapsed(state.now),
              trackColor: colors.surface.withValues(alpha: 0.7),
              duration: const Duration(milliseconds: 400),
            ),
          ],
        ],
      ),
    );
  }
}

/// When each prayer's time is over, in words.
String _endsWhen(QadaPrayer prayer) => switch (prayer) {
  QadaPrayer.fajr => 'ends at sunrise',
  QadaPrayer.dhuhr => 'ends when Asr begins',
  QadaPrayer.asr => 'ends at sunset',
  QadaPrayer.maghrib => 'ends when Isha begins',
  QadaPrayer.isha || QadaPrayer.witr => 'ends at Fajr',
};

/// What closes each prayer's time.
String _endsWith(QadaPrayer prayer) => switch (prayer) {
  QadaPrayer.fajr => 'Sunrise',
  QadaPrayer.dhuhr => 'Asr',
  QadaPrayer.asr => 'Sunset',
  QadaPrayer.maghrib => 'Isha',
  QadaPrayer.isha || QadaPrayer.witr => 'Fajr',
};

class _PrayerRow extends StatelessWidget {
  final PrayerWindow window;
  final bool h24;
  final bool isNow;
  final bool isOver;
  final bool reminder;

  /// Null while reminders are off altogether.
  final VoidCallback? onReminder;

  const _PrayerRow({
    required this.window,
    required this.h24,
    required this.isNow,
    required this.isOver,
    required this.reminder,
    required this.onReminder,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prayer = window.prayer;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: isOver ? 0.55 : 1,
      child: Container(
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 12.w, 12.h),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isNow ? colors.accent : colors.line,
            width: isNow ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44.r,
              height: 44.r,
              decoration: BoxDecoration(color: prayer.tint(colors), shape: BoxShape.circle),
              child: Icon(prayer.icon, size: 20.r, color: colors.ink),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        prayer.label,
                        style: context.text.body.copyWith(fontSize: 16.sp, fontWeight: FontWeight.w600),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        prayer.arabic,
                        textDirection: TextDirection.rtl,
                        style: context.text.arabic.copyWith(
                          fontSize: 15.sp,
                          height: 1.2,
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Until ${formatClock(window.end, h24: h24)} · ${_endsWith(prayer)}',
                    style: context.text.caption.copyWith(
                      fontFeatures: _figures,
                      color: isNow ? colors.accent : null,
                      fontWeight: isNow ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatClock(window.start, h24: h24),
              style: context.text.title.copyWith(fontSize: 22.sp, fontFeatures: _figures),
            ),
            SizedBox(width: 10.w),
            CircleIconButton(
              icon: reminder ? CupertinoIcons.bell_fill : CupertinoIcons.bell_slash,
              filled: reminder,
              semanticLabel: reminder
                  ? 'Turn off the ${prayer.label} reminder'
                  : 'Turn on the ${prayer.label} reminder',
              onPressed: onReminder,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22.r, color: colors.accent),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: context.text.caption),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            trailing,
          ],
        ),
      ),
    );
  }
}
