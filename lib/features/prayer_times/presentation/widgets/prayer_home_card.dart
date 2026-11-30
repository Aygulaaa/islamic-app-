import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/prayer_times/presentation/pages/prayer_times_page.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_clock.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_style.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

/// The prayer on Home: whose time it is and until when, or what comes next;
/// opens the prayer times page. Before a place is known, asks for one.
class PrayerHomeCard extends StatelessWidget {
  const PrayerHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<PrayerTimesCubit>().state;
    final h24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final ready = state.status == PrayerTimesStatus.ready;
    final current = ready ? state.current : null;
    final next = ready ? state.next : null;
    final shown = current ?? next;

    final String label;
    final String title;
    final Widget detail;
    if (current != null) {
      label = '${current.prayer.label} time'.toUpperCase();
      title = 'Pray before ${formatClock(current.end, h24: h24)}';
      detail = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppProgressBar(
            value: current.elapsed(state.now),
            trackColor: colors.surface.withValues(alpha: 0.7),
          ),
          SizedBox(height: 6.h),
          Text('${formatSpan(current.end.difference(state.now))} left', style: context.text.caption),
        ],
      );
    } else if (next != null) {
      label = 'NEXT PRAYER';
      title = '${next.prayer.label} at ${formatClock(next.start, h24: h24)}';
      detail = Text('In ${formatSpan(next.start.difference(state.now))}', style: context.text.caption);
    } else {
      label = 'PRAYER TIMES';
      title = state.locating ? 'Finding where you are…' : "See today's times";
      detail = Text(
        state.problem == null
            ? 'Allow location to work them out where you are.'
            : locationProblemText(state.problem!),
        style: context.text.caption,
      );
    }

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.75,
      onPressed: () => ready
          ? PrayerTimesPage.open(context)
          : context.read<PrayerTimesCubit>().askForLocation(),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: shown?.prayer.tint(colors) ?? colors.butter,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            EightPointStar(
              size: 64.r,
              strokeWidth: 1.4,
              color: colors.accent.withValues(alpha: 0.55),
              child: state.locating
                  ? CupertinoActivityIndicator(color: colors.accent)
                  : Icon(
                      shown?.prayer.icon ?? CupertinoIcons.location,
                      size: 22.r,
                      color: colors.accent,
                    ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.text.label.copyWith(color: colors.accent)),
                  SizedBox(height: 4.h),
                  Text(
                    title,
                    style: context.text.title.copyWith(
                      fontFeatures: const [FontFeature.liningFigures()],
                    ),
                  ),
                  SizedBox(height: 8.h),
                  detail,
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
              child: Icon(
                ready ? CupertinoIcons.arrow_right : CupertinoIcons.location_fill,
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
