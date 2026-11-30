import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

/// The app's thin progress line: accent on a hairline track, no numbers.
///
/// [secondary] draws a softer fill behind [value], e.g. how far the reader
/// has ever got, while [value] is where they are now.
class AppProgressBar extends StatelessWidget {
  final double value;
  final double? secondary;

  /// Defaults to 4.h.
  final double? height;
  final Color? color;
  final Color? trackColor;
  final Duration duration;

  const AppProgressBar({
    super.key,
    required this.value,
    this.secondary,
    this.height,
    this.color,
    this.trackColor,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = color ?? colors.accent;
    final h = height ?? 4.h;

    Widget bar(double fraction, Color color) => AnimatedFractionallySizedBox(
      duration: duration,
      curve: Curves.easeOut,
      alignment: Alignment.centerLeft,
      widthFactor: fraction.clamp(0.0, 1.0),
      child: Container(color: color),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(h / 2),
      child: Container(
        height: h,
        color: trackColor ?? colors.line,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (secondary != null) bar(secondary!, fill.withValues(alpha: 0.3)),
            bar(value, fill),
          ],
        ),
      ),
    );
  }
}
