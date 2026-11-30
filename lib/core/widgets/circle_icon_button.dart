import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

/// Small round icon button: outlined on the surface, or filled with the
/// accent. Dims when [onPressed] is null.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;
  final String? semanticLabel;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 38.r,
          height: 38.r,
          decoration: BoxDecoration(
            color: filled
                ? colors.accent.withValues(alpha: enabled ? 1 : 0.3)
                : colors.surface,
            shape: BoxShape.circle,
            border: filled ? null : Border.all(color: colors.line),
          ),
          child: Icon(
            icon,
            size: 17.r,
            color: filled ? colors.onAccent : colors.ink.withValues(alpha: enabled ? 1 : 0.35),
          ),
        ),
      ),
    );
  }
}
