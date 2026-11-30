import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

/// A card shaped like a mihrab: pointed arch on top, rounded corners below,
/// with a thin inner outline following the same shape.
class ArchCard extends StatelessWidget {
  final Color color;
  final Widget child;

  /// Height of the arch part; content starts below it.
  static double get archHeight => 64.r;

  const ArchCard({super.key, required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const _ArchClipper(),
      child: CustomPaint(
        foregroundPainter: _ArchOutlinePainter(
          context.colors.ink.withValues(alpha: 0.14),
        ),
        child: Container(
          color: color,
          padding: EdgeInsets.fromLTRB(26.w, archHeight + 6.h, 26.w, 28.h),
          child: child,
        ),
      ),
    );
  }
}

Path _archPath(Size size, {double inset = 0}) {
  final radius = 26.r;
  final left = inset;
  final right = size.width - inset;
  final top = inset;
  final bottom = size.height - inset;
  final centerX = size.width / 2;
  final shoulder = top + ArchCard.archHeight;

  return Path()
    ..moveTo(left, bottom - radius)
    ..lineTo(left, shoulder)
    ..cubicTo(
      left,
      top + ArchCard.archHeight * 0.4,
      centerX - (centerX - left) * 0.5,
      top + ArchCard.archHeight * 0.12,
      centerX,
      top,
    )
    ..cubicTo(
      centerX + (right - centerX) * 0.5,
      top + ArchCard.archHeight * 0.12,
      right,
      top + ArchCard.archHeight * 0.4,
      right,
      shoulder,
    )
    ..lineTo(right, bottom - radius)
    ..arcToPoint(
      Offset(right - radius, bottom),
      radius: Radius.circular(radius),
    )
    ..lineTo(left + radius, bottom)
    ..arcToPoint(Offset(left, bottom - radius), radius: Radius.circular(radius))
    ..close();
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper();

  @override
  Path getClip(Size size) => _archPath(size);

  @override
  bool shouldReclip(_ArchClipper oldClipper) => false;
}

class _ArchOutlinePainter extends CustomPainter {
  final Color color;

  const _ArchOutlinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _archPath(size, inset: 9),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ArchOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
