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
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_add_days_sheet.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

/// Cormorant draws old-style figures by default (a 1 looks like an I); counts
/// read better as lining, equal-width digits.
const _figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

/// Keeps count of missed prayers: how many of each are still owed, a check
/// to mark one made up, a plus to add one, and whole days at once.
class QadaPage extends StatefulWidget {
  const QadaPage({super.key});

  static void open(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(builder: (_) => const QadaPage()),
    );
  }

  @override
  State<QadaPage> createState() => _QadaPageState();
}

class _QadaPageState extends State<QadaPage> {
  @override
  void initState() {
    super.initState();
    context.read<QadaCubit>().reload();
  }

  Future<void> _editCount(QadaPrayer prayer, int current) async {
    final controller = TextEditingController(text: '$current');
    final cubit = context.read<QadaCubit>();
    final value = await showCupertinoDialog<int>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text('${prayer.label} owed'),
        content: Padding(
          padding: EdgeInsets.only(top: 12.h),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(int.tryParse(controller.text)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) cubit.setOwed(prayer, value, prayer.label);
  }

  void _confirmClear() {
    final cubit = context.read<QadaCubit>();
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Clear all counts?'),
        content: const Text('Owed and made-up prayers go back to zero.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              cubit.clear();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CupertinoPageScaffold(
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<QadaCubit, QadaState>(
            builder: (context, state) {
              final ledger = state.ledger;
              final cubit = context.read<QadaCubit>();

              return Stack(
                children: [
                  ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      20.w,
                      6.h,
                      20.w,
                      96.h + MediaQuery.paddingOf(context).bottom,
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
                            Text('MISSED PRAYERS', style: context.text.label),
                            SizedBox(height: 6.h),
                            Text('Qada', style: context.text.display),
                            SizedBox(height: 8.h),
                            Text(
                              'Count the prayers you owe, and mark each one '
                              'as you make it up.',
                              style: context.text.caption.copyWith(fontSize: 14.sp),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 22.h),
                      FadeIn(index: 1, child: _Summary(ledger: ledger)),
                      SizedBox(height: 28.h),
                      FadeIn(
                        index: 2,
                        child: Row(
                          children: [
                            Expanded(child: Text('Prayers', style: context.text.title)),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              onPressed: () => showQadaAddDaysSheet(context),
                              child: Row(
                                children: [
                                  Icon(CupertinoIcons.calendar_badge_plus, size: 16.r, color: colors.accent),
                                  SizedBox(width: 6.w),
                                  Text(
                                    'Add days',
                                    style: context.text.caption.copyWith(
                                      color: colors.accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),
                      for (final (i, prayer) in ledger.prayers.indexed)
                        FadeIn(
                          index: i + 3,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 10.h),
                            child: _PrayerRow(
                              prayer: prayer,
                              owed: ledger.owedFor(prayer),
                              madeUp: ledger.madeUpFor(prayer),
                              onMadeUp: () {
                                HapticFeedback.mediumImpact();
                                cubit.makeUp(prayer, prayer.label);
                              },
                              onAdd: () {
                                HapticFeedback.selectionClick();
                                cubit.addMissed(prayer, prayer.label);
                              },
                              onEdit: () => _editCount(prayer, ledger.owedFor(prayer)),
                            ),
                          ),
                        ),
                      SizedBox(height: 18.h),
                      _WitrSetting(value: ledger.includeWitr, onChanged: cubit.setWitr),
                      SizedBox(height: 22.h),
                      AppButton.tonal(
                        label: 'Add missed days',
                        icon: CupertinoIcons.calendar_badge_plus,
                        onPressed: () => showQadaAddDaysSheet(context),
                      ),
                      if (!ledger.isEmpty)
                        Center(
                          child: CupertinoButton(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            onPressed: _confirmClear,
                            child: Text(
                              'Clear all counts',
                              style: context.text.caption.copyWith(
                                color: colors.rose,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Positioned(
                    left: 20.w,
                    right: 20.w,
                    bottom: 16.h + MediaQuery.paddingOf(context).bottom,
                    child: _UndoBar(state: state),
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

/// The big number still owed, what has been made up, and the line between.
class _Summary extends StatelessWidget {
  final QadaLedger ledger;

  const _Summary({required this.ledger});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = ledger.totalOwed == 0 && ledger.totalMadeUp > 0;

    return ArchCard(
      color: colors.sage,
      child: Column(
        children: [
          Text(
            done ? 'ALL MADE UP' : 'STILL TO MAKE UP',
            style: context.text.label.copyWith(color: colors.accent),
          ),
          SizedBox(height: 6.h),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: Text(
              done ? 'Alhamdulillah' : formatCount(ledger.totalOwed),
              key: ValueKey(done ? -1 : ledger.totalOwed),
              style: context.text.display.copyWith(
                fontSize: done ? 40.sp : 58.sp,
                fontFeatures: _figures,
              ),
            ),
          ),
          Text(
            ledger.isEmpty
                ? 'Add the prayers you missed to start counting'
                : '${formatCount(ledger.totalMadeUp)} made up so far',
            textAlign: TextAlign.center,
            style: context.text.caption,
          ),
          SizedBox(height: 18.h),
          AppProgressBar(
            value: ledger.progress,
            trackColor: colors.surface.withValues(alpha: 0.7),
            duration: const Duration(milliseconds: 400),
          ),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  final QadaPrayer prayer;
  final int owed;
  final int madeUp;
  final VoidCallback onMadeUp;
  final VoidCallback onAdd;
  final VoidCallback onEdit;

  const _PrayerRow({
    required this.prayer,
    required this.owed,
    required this.madeUp,
    required this.onMadeUp,
    required this.onAdd,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 12.w, 12.h),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: colors.line),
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
                  madeUp == 0 ? 'None made up yet' : '${formatCount(madeUp)} made up',
                  style: context.text.caption,
                ),
              ],
            ),
          ),
          // Tap the number to correct it.
          CupertinoButton(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            minimumSize: Size.zero,
            onPressed: onEdit,
            child: Text(
              formatCount(owed),
              style: context.text.title.copyWith(
                fontSize: 24.sp,
                fontFeatures: _figures,
              ),
            ),
          ),
          SizedBox(width: 4.w),
          CircleIconButton(
            icon: CupertinoIcons.checkmark_alt,
            filled: true,
            semanticLabel: 'Made up one ${prayer.label}',
            onPressed: owed == 0 ? null : onMadeUp,
          ),
          SizedBox(width: 8.w),
          CircleIconButton(
            icon: CupertinoIcons.plus,
            semanticLabel: 'Add a missed ${prayer.label}',
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

class _WitrSetting extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _WitrSetting({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.moon, size: 22.r, color: colors.accent),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Count Witr', style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
                Text('Wajib in the Hanafi school', style: context.text.caption),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: colors.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// "Fajr made up · Undo", for a few seconds after every change.
class _UndoBar extends StatefulWidget {
  final QadaState state;

  const _UndoBar({required this.state});

  @override
  State<_UndoBar> createState() => _UndoBarState();
}

class _UndoBarState extends State<_UndoBar> {
  @override
  void didUpdateWidget(_UndoBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final state = widget.state;
    if (state.previous == null || state == oldWidget.state) return;
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && widget.state == state) context.read<QadaCubit>().dismissUndo();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final visible = widget.state.previous != null;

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
                    widget.state.lastAction ?? '',
                    style: context.text.body.copyWith(color: colors.background),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  minimumSize: Size.zero,
                  onPressed: context.read<QadaCubit>().undo,
                  child: Text(
                    'Undo',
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
