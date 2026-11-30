import 'package:flutter/cupertino.dart';

/// A coat hanger in the thin line style of the Cupertino icons: the button
/// that opens the main character's wardrobe.
class HangerIcon extends StatelessWidget {
  final double size;
  final Color color;

  const HangerIcon({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _HangerPainter(color),
    );
  }
}

class _HangerPainter extends CustomPainter {
  final Color color;

  const _HangerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 × 24 grid, like the icon fonts.
    final unit = size.width / 24;
    Offset at(double x, double y) => Offset(x * unit, y * unit);

    final path = Path()
      // The hook: from the neck up and round, ending open on the left.
      ..moveTo(12 * unit, 10.2 * unit)
      ..lineTo(12 * unit, 8.6 * unit)
      ..arcToPoint(
        at(9.6, 6.2),
        radius: Radius.circular(2.4 * unit),
        largeArc: true,
        clockwise: false,
      )
      // The shoulders and the bar.
      ..moveTo(12 * unit, 10.2 * unit)
      ..lineTo(2.6 * unit, 17.2 * unit)
      ..lineTo(21.4 * unit, 17.2 * unit)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * unit
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HangerPainter oldDelegate) => oldDelegate.color != color;
}
