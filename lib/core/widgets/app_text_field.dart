import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  const AppTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CupertinoTextField(
      controller: widget.controller,
      placeholder: widget.placeholder,
      obscureText: _obscured,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      cursorColor: colors.accent,
      style: context.text.body.copyWith(fontSize: 16.sp),
      placeholderStyle: context.text.body.copyWith(
        fontSize: 16.sp,
        color: colors.inkSoft,
      ),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 17.h),
      prefix: Padding(
        padding: EdgeInsets.only(left: 16.w),
        child: Icon(widget.icon, size: 18.r, color: colors.inkSoft),
      ),
      suffix: widget.obscureText
          ? CupertinoButton(
              padding: EdgeInsets.only(right: 14.w),
              minimumSize: Size.zero,
              onPressed: () => setState(() => _obscured = !_obscured),
              child: Icon(
                _obscured ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                size: 18.r,
                color: colors.inkSoft,
              ),
            )
          : null,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: colors.line),
      ),
    );
  }
}
