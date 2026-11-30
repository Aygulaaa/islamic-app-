import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

/// Outline of the eight-pointed star (Rub el Hizb) with an optional child.
class EightPointStar extends StatelessWidget {
  final double size;

  /// Defaults to the theme accent.
  final Color? color;
  final double strokeWidth;
  final Widget? child;

  const EightPointStar({
    super.key,
    required this.size,
    this.color,
    this.strokeWidth = 1.2,
    this.child,
  });

  /// The star's outline around [center]. A true octagram uses an [inner]
  /// ratio of ~0.765; the default is slightly rounder to fit 3 digits.
  static Path path(Offset center, double outer, {double inner = 0.8}) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final radius = i.isEven ? outer : outer * inner;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _StarPainter(
          color: color ?? context.colors.accent,
          strokeWidth: strokeWidth,
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// A surah or ayah number framed by the star.
class NumberStar extends StatelessWidget {
  final int number;

  /// Defaults to 40.r.
  final double? size;

  const NumberStar({super.key, required this.number, this.size});

  @override
  Widget build(BuildContext context) {
    final size = this.size ?? 40.r;

    return EightPointStar(
      size: size,
      color: context.colors.accent.withValues(alpha: 0.6),
      child: Text(
        '$number',
        style: context.text.caption.copyWith(
          color: context.colors.ink,
          fontSize: size * 0.29,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _StarPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final outer = size.shortestSide / 2 - strokeWidth;

    canvas.drawPath(
      EightPointStar.path(size.center(Offset.zero), outer),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
