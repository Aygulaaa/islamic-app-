import 'dart:ui';

/// A four-pointed sparkle with gently curved sides, centred on [center].
/// A smaller [pinch] gives thinner rays.
Path sparklePath(Offset center, double radius, {double pinch = 0.16}) {
  final c = center;
  final r = radius;
  final k = r * pinch;
  return Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
    ..close();
}
