import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_progress_bar.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/qada/presentation/pages/qada_page.dart';
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

/// The qada count on Home: what is still owed and the made-up line; opens
/// the Qada page.
class QadaHomeCard extends StatelessWidget {
  const QadaHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ledger = context.watch<QadaCubit>().state.ledger;
    final owed = ledger.totalOwed;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.75,
      onPressed: () => QadaPage.open(context),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: colors.sky,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            EightPointStar(
              size: 64.r,
              strokeWidth: 1.4,
              color: colors.accent.withValues(alpha: 0.55),
              child: Icon(CupertinoIcons.checkmark_seal, size: 22.r, color: colors.accent),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'QADA PRAYERS',
                    style: context.text.label.copyWith(color: colors.accent),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    ledger.isEmpty
                        ? 'Track missed prayers'
                        : owed == 0
                        ? 'All made up'
                        : '${formatCount(owed)} to make up',
                    style: context.text.title.copyWith(
                      fontFeatures: const [FontFeature.liningFigures()],
                    ),
                  ),
                  SizedBox(height: 8.h),
                  if (ledger.isEmpty)
                    Text('Count them, then mark each one done.', style: context.text.caption)
                  else
                    AppProgressBar(
                      value: ledger.progress,
                      trackColor: colors.surface.withValues(alpha: 0.7),
                    ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
              child: Icon(CupertinoIcons.arrow_right, size: 16.r, color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
