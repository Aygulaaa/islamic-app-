import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

enum _Unit {
  days('days', 1),
  weeks('weeks', 7),
  months('months', 30),
  years('years', 365);

  final String label;
  final int dayCount;

  const _Unit(this.label, this.dayCount);
}

/// A sheet for adding whole stretches of missed time: a number and a unit,
/// with the number of prayers it adds shown before confirming.
Future<void> showQadaAddDaysSheet(BuildContext context) {
  final cubit = context.read<QadaCubit>();
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (_) => BlocProvider.value(value: cubit, child: const _AddDaysSheet()),
  );
}

class _AddDaysSheet extends StatefulWidget {
  const _AddDaysSheet();

  @override
  State<_AddDaysSheet> createState() => _AddDaysSheetState();
}

class _AddDaysSheetState extends State<_AddDaysSheet> {
  static const _maxAmount = 60;
  int _amount = 1;
  _Unit _unit = _Unit.days;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final perDay = context.watch<QadaCubit>().state.ledger.prayers.length;
    final days = _amount * _unit.dayCount;

    Widget picker<T>({
      required List<T> items,
      required int selected,
      required String Function(T) label,
      required ValueChanged<int> onChanged,
    }) => CupertinoPicker(
      itemExtent: 40.h,
      scrollController: FixedExtentScrollController(initialItem: selected),
      selectionOverlay: CupertinoPickerDefaultSelectionOverlay(
        background: colors.sage.withValues(alpha: 0.6),
      ),
      onSelectedItemChanged: onChanged,
      children: [
        for (final item in items)
          Center(child: Text(label(item), style: context.text.body.copyWith(fontSize: 18.sp))),
      ],
    );

    return Container(
      padding: EdgeInsets.fromLTRB(22.w, 12.h, 22.w, 22.h + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: colors.line,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
          SizedBox(height: 18.h),
          Text('ADD MISSED TIME', style: context.text.label),
          SizedBox(height: 6.h),
          Text('How long were prayers missed?', style: context.text.title),
          SizedBox(height: 4.h),
          Text(
            'Each day adds one of every prayer. A month counts as 30 days, '
            'a year as 365.',
            style: context.text.caption,
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 170.h,
            child: Row(
              children: [
                Expanded(
                  child: picker(
                    items: [for (var i = 1; i <= _maxAmount; i++) i],
                    selected: _amount - 1,
                    label: (n) => '$n',
                    onChanged: (i) => setState(() => _amount = i + 1),
                  ),
                ),
                Expanded(
                  child: picker(
                    items: _Unit.values,
                    selected: _unit.index,
                    label: (unit) => unit.label,
                    onChanged: (i) => setState(() => _unit = _Unit.values[i]),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'Adds ${formatCount(days * perDay)} prayers',
            textAlign: TextAlign.center,
            style: context.text.caption.copyWith(color: colors.ink, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 14.h),
          AppButton(
            label: 'Add',
            icon: CupertinoIcons.plus,
            onPressed: () {
              context.read<QadaCubit>().addDays(days);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
