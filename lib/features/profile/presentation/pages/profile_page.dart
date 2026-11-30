import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/theme/theme_cubit.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_state.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _confirmSignOut(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Sign out?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<AuthCubit>().signOut();
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final name = (user?.name.isNotEmpty ?? false) ? user!.name : 'Friend';

    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 32.h),
          children: [
            FadeIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('YOUR SPACE', style: context.text.label),
                  SizedBox(height: 6.h),
                  Text('Profile', style: context.text.display),
                  SizedBox(height: 24.h),
                  Row(
                    children: [
                      Container(
                        width: 64.r,
                        height: 64.r,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.sage,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          name[0].toUpperCase(),
                          style: context.text.display.copyWith(fontSize: 30.sp),
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(child: Text(name, style: context.text.title)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            FadeIn(
              index: 1,
              child: Row(
                children: [
                  _StatTile(
                    label: 'Points',
                    value: user?.totalPoints ?? 0,
                    color: colors.butter,
                  ),
                  SizedBox(width: 10.w),
                  _StatTile(
                    label: 'Prayers',
                    value: user?.totalNamaz ?? 0,
                    color: colors.sky,
                  ),
                  SizedBox(width: 10.w),
                  _StatTile(
                    label: 'Coins',
                    value: user?.coins ?? 0,
                    color: colors.lavender,
                  ),
                ],
              ),
            ),
            SizedBox(height: 28.h),
            FadeIn(
              index: 2,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: colors.line),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.moon_stars,
                      size: 24.r,
                      color: colors.accent,
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Night theme',
                            style: context.text.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Easier on the eyes after dark',
                            style: context.text.caption,
                          ),
                        ],
                      ),
                    ),
                    CupertinoSwitch(
                      value: colors.isDark,
                      activeTrackColor: colors.accent,
                      onChanged: context.read<ThemeCubit>().setNight,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 28.h),
            FadeIn(
              index: 3,
              child: AppButton.tonal(
                label: 'Sign out',
                icon: CupertinoIcons.square_arrow_right,
                onPressed: () => _confirmSignOut(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 14.w),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: context.text.display.copyWith(fontSize: 28.sp),
            ),
            Text(label, style: context.text.caption),
          ],
        ),
      ),
    );
  }
}
