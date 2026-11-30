import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';

/// What moves in a background picture: lamps and fires that breathe and
/// flicker, shafts of light that slowly brighten and fade, rain, mist
/// drifting across a valley. Laid over the picture inside the same box (and
/// the same camera drift), its layers are placed in the picture's own
/// coordinates and cropped like it (`BoxFit.cover`), so a glow stays on its
/// lamp on every screen.
///
/// One ticker and one painter draw every layer; nothing is stored between
/// frames. Motion stops when the system asks for reduced motion.
class LivingSceneryLayer extends StatefulWidget {
  final LivingScenery scenery;

  const LivingSceneryLayer({super.key, required this.scenery});

  @override
  State<LivingSceneryLayer> createState() => _LivingSceneryLayerState();
}

class _LivingSceneryLayerState extends State<LivingSceneryLayer> with SingleTickerProviderStateMixin {
  final _seconds = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          willChange: true,
          painter: _SceneryPainter(seconds: _seconds, scenery: widget.scenery),
        ),
      ),
    );
  }
}

class _SceneryPainter extends CustomPainter {
  final ValueListenable<double> seconds;
  final LivingScenery scenery;

  _SceneryPainter({required this.seconds, required this.scenery}) : super(repaint: seconds);

  // ---- Deterministic randomness, so nothing is stored between frames. ----

  static double _noise(int a, int b) {
    var h = (a * 374761393 + b * 668265263) & 0x7fffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
    return ((h ^ (h >> 16)) & 0xffffff) / 0x1000000;
  }

  /// Smooth noise in [0, 1): random values at whole [t], eased between.
  static double _smooth(double t, int seed) {
    final i = t.floor();
    final f = t - i;
    final e = f * f * (3 - 2 * f);
    return _noise(i, seed) * (1 - e) + _noise(i + 1, seed) * e;
  }

  /// The picture's rectangle on [size], cropped like `BoxFit.cover`.
  Rect _picture(Size size) {
    final aspect = scenery.aspectRatio;
    if (aspect <= 0) return Offset.zero & size;
    if (aspect > size.width / size.height) {
      final width = size.height * aspect;
      return Rect.fromLTWH((size.width - width) / 2, 0, width, size.height);
    }
    final height = size.width / aspect;
    return Rect.fromLTWH(0, (size.height - height) / 2, size.width, height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final picture = _picture(size);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (final (i, layer) in scenery.layers.indexed) {
      switch (layer.kind) {
        case LivingKind.mist:
          _mist(canvas, picture, layer, t, i);
        case LivingKind.rays:
          _rays(canvas, picture, layer, t, i);
        case LivingKind.glow:
          _glow(canvas, picture, layer, t, i);
        case LivingKind.rain:
          _rain(canvas, size, picture, layer, t, i);
      }
    }
    canvas.restore();
  }

  /// How bright a light is at [t]: 1 is its full strength.
  static double _flicker(Flicker flicker, double t, int seed) => switch (flicker) {
    Flicker.lamp => 0.86 + 0.14 * math.sin(2 * math.pi * (t / 4.6 + _noise(seed, 1))),
    Flicker.candle =>
      0.78 + 0.14 * _smooth(t * 2.2, seed) + 0.08 * _smooth(t * 7.5, seed + 9),
    Flicker.fire =>
      0.62 + 0.22 * _smooth(t * 3.4, seed) + 0.16 * _smooth(t * 10, seed + 9),
    // Steady, but now and then it stutters for a moment.
    Flicker.bulb => _smooth(t * 0.45, seed) > 0.82
        ? 0.35 + 0.65 * _noise((t * 22).floor(), seed + 3)
        : 0.94 + 0.06 * _smooth(t * 3, seed + 5),
  };

  void _glow(Canvas canvas, Rect picture, LivingLayer layer, double t, int seed) {
    final level = _flicker(layer.flicker, t, seed);
    final center = Offset(
      picture.left + layer.x * picture.width,
      picture.top + layer.y * picture.height,
    );
    // A fire's light also leans and stretches a little.
    final restless = layer.flicker == Flicker.fire || layer.flicker == Flicker.candle;
    final radius = layer.radius * picture.width * (restless ? 0.94 + 0.08 * level : 1);
    final color = Color(layer.color);
    final alpha = (0.5 * layer.strength * level).clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          center,
          radius,
          [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.42),
            color.withValues(alpha: alpha * 0.12),
            color.withValues(alpha: 0),
          ],
          const [0, 0.25, 0.6, 1],
        ),
    );
  }

  void _rays(Canvas canvas, Rect picture, LivingLayer layer, double t, int seed) {
    final origin = Offset(
      picture.left + layer.x * picture.width,
      picture.top + layer.y * picture.height,
    );
    final reach = layer.length * picture.height;
    final color = Color(layer.color);
    // The whole window brightens and dims, like clouds passing the sun.
    final breathing = 0.75 + 0.25 * math.sin(2 * math.pi * (t / 11 + _noise(seed, 1)));
    const beams = 5;
    for (var b = 0; b < beams; b++) {
      final share = b / (beams - 1) - 0.5;
      final drift = math.sin(2 * math.pi * (t / 23 + _noise(seed, b + 2))) * 1.2;
      final angle = (layer.angle + layer.spread * share + drift) * math.pi / 180;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final across = Offset(-direction.dy, direction.dx);
      final width = picture.width * (0.07 + 0.08 * _noise(seed, b + 20));
      final far = origin + direction * reach * (0.75 + 0.25 * _noise(seed, b + 30));
      final shimmer = 0.6 + 0.4 * _smooth(t * 0.18 + b * 3.1, seed + b);
      final alpha = 0.16 * layer.strength * breathing * shimmer;

      // Three widths stacked, so the beam's edges are soft.
      for (final (spreadFactor, part) in const [(1.0, 0.45), (0.65, 0.35), (0.35, 0.3)]) {
        final halfNear = width * 0.12 * spreadFactor;
        final halfFar = width * spreadFactor;
        canvas.drawPath(
          Path()
            ..moveTo(origin.dx + across.dx * halfNear, origin.dy + across.dy * halfNear)
            ..lineTo(far.dx + across.dx * halfFar, far.dy + across.dy * halfFar)
            ..lineTo(far.dx - across.dx * halfFar, far.dy - across.dy * halfFar)
            ..lineTo(origin.dx - across.dx * halfNear, origin.dy - across.dy * halfNear)
            ..close(),
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = ui.Gradient.linear(origin, far, [
              color.withValues(alpha: alpha * part),
              color.withValues(alpha: alpha * part * 0.5),
              color.withValues(alpha: 0),
            ], const [0, 0.45, 1]),
        );
      }
    }
  }

  void _mist(Canvas canvas, Rect picture, LivingLayer layer, double t, int seed) {
    final color = Color(layer.color);
    final centerY = picture.top + layer.y * picture.height;
    final band = math.max(layer.height * picture.height, 1.0);
    final span = picture.width * 1.6;
    const blobs = 9;
    for (var i = 0; i < blobs; i++) {
      final radius = picture.width * (0.28 + 0.22 * _noise(seed, i + 1));
      // Each bank drifts at its own pace and wraps round.
      final speed = (8 + 10 * _noise(seed, i + 11)) * layer.speed * (i.isEven ? 1 : 0.7);
      final x = picture.left - picture.width * 0.3 +
          ((_noise(seed, i + 21) * span + t * speed) % span);
      final y = centerY +
          (_noise(seed, i + 31) - 0.5) * band +
          math.sin(2 * math.pi * (t / 17 + _noise(seed, i + 41))) * band * 0.12;
      final breathe = 0.7 + 0.3 * math.sin(2 * math.pi * (t / 13 + _noise(seed, i + 51)));
      final alpha = 0.2 * layer.strength * breathe;
      final squash = (band / radius).clamp(0.25, 0.8);
      canvas
        ..save()
        ..translate(x, y)
        ..scale(1, squash)
        ..drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              radius,
              [color.withValues(alpha: alpha), color.withValues(alpha: alpha * 0.45), color.withValues(alpha: 0)],
              const [0, 0.5, 1],
            ),
        )
        ..restore();
    }
  }

  void _rain(Canvas canvas, Size size, Rect picture, LivingLayer layer, double t, int seed) {
    final area = layer.area;
    final rect = area == null
        ? Offset.zero & size
        : Rect.fromLTRB(
            picture.left + area[0] * picture.width,
            picture.top + area[1] * picture.height,
            picture.left + area[2] * picture.width,
            picture.top + area[3] * picture.height,
          ).intersect(Offset.zero & size);
    if (rect.isEmpty) return;

    final unit = size.shortestSide / 390;
    final count = (160 * layer.strength * rect.width * rect.height / (390 * 844 * unit * unit))
        .clamp(6, 220)
        .round();
    const slant = 0.16; // gently blown sideways
    final buckets = [<double>[], <double>[], <double>[]];
    for (var i = 0; i < count; i++) {
      final length = (14 + 16 * _noise(seed, i * 3 + 1)) * unit;
      final speed = (820 + 520 * _noise(seed, i * 3 + 2)) * unit;
      final travel = rect.height + length;
      final y = rect.top - length + (_noise(seed, i * 3 + 3) * travel + t * speed) % travel;
      final x = rect.left +
          (_noise(seed + 7, i) * (rect.width + rect.height * slant) - rect.height * slant) +
          (y - rect.top) * slant;
      buckets[i % 3].addAll([x, y, x + length * slant, y + length]);
    }
    canvas
      ..save()
      ..clipRect(rect);
    for (final (i, lines) in buckets.indexed) {
      if (lines.isEmpty) continue;
      canvas.drawRawPoints(
        ui.PointMode.lines,
        Float32List.fromList(lines),
        Paint()
          ..color = const Color(0xFFE4ECF2).withValues(alpha: (0.1 + 0.07 * i) * (0.5 + layer.strength))
          ..strokeWidth = (0.8 + 0.25 * i) * unit
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SceneryPainter oldDelegate) =>
      oldDelegate.scenery != scenery || oldDelegate.seconds != seconds;
}
