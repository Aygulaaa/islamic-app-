import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/sparkle.dart';

/// Opaque page background: a quiet starry night in the dark theme, a dawn
/// sky with twinkling gold stars in the light one. Opaque matters: Cupertino
/// routes paint a dimming barrier under each page that would otherwise show
/// through.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ColoredBox(
      color: colors.background,
      child: Stack(
        children: [
          // One sky widget at a fixed index, so switching themes keeps the
          // page below (scroll position, animations) instead of rebuilding it.
          Positioned.fill(
            child: colors.isDark ? const _NightSky() : const _DawnSky(),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// A soft moonlight glow at the top and a faint field of stars.
class _NightSky extends StatelessWidget {
  const _NightSky();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      children: [
        Positioned(
          top: -260,
          left: -120,
          right: -120,
          height: 560,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [colors.glow, colors.glow.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _StarsPainter(colors.ink.withValues(alpha: 0.5)),
          ),
        ),
      ],
    );
  }
}

class _StarsPainter extends CustomPainter {
  final Color color;

  const _StarsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Fixed seed: the same quiet sky on every screen, thinning out downwards.
    final random = math.Random(7);
    final paint = Paint()..color = color;

    for (var i = 0; i < 46; i++) {
      final dy = math.pow(random.nextDouble(), 1.8) * size.height * 0.55;
      final dx = random.nextDouble() * size.width;
      final radius = random.nextDouble() * 0.9 + 0.3;
      paint.color = color.withValues(
        alpha: color.a * (0.25 + random.nextDouble() * 0.75),
      );
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter oldDelegate) => oldDelegate.color != color;
}

/// Sunrise: a rose-peach sky melting into the page colour, a golden sun glow,
/// a lavender haze, and gold stars that slowly twinkle.
class _DawnSky extends StatefulWidget {
  const _DawnSky();

  @override
  State<_DawnSky> createState() => _DawnSkyState();
}

class _DawnSkyState extends State<_DawnSky>
    with SingleTickerProviderStateMixin {
  // Every star's motion is periodic in one loop, so repeating is seamless.
  late final _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Honour the system "reduce motion" setting with a still sky.
    if (MediaQuery.disableAnimationsOf(context)) {
      _twinkle.stop();
    } else if (!_twinkle.isAnimating) {
      _twinkle.repeat();
    }
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final page = colors.background;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.22, 0.5, 0.78],
              colors: [
                const Color(0xFFF4C9B8),
                const Color(0xFFF8DBC4),
                const Color(0xFFFBEBDB),
                page,
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.6, -1.05),
              radius: 1.1,
              colors: [colors.glow, colors.glow.withValues(alpha: 0)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-1, -0.95),
              radius: 0.9,
              colors: [Color(0x73E4D3F4), Color(0x00E4D3F4)],
            ),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            willChange: true,
            painter: _DawnStarsPainter(
              twinkle: _twinkle,
              color: const Color(0xFFC08A2E),
            ),
          ),
        ),
      ],
    );
  }
}

typedef _Star = ({double x, double y, double size, double alpha, double phase});

class _DawnStarsPainter extends CustomPainter {
  final Animation<double> twinkle;
  final Color color;

  _DawnStarsPainter({required this.twinkle, required this.color})
    : super(repaint: twinkle);

  // Positions are fractions of the page, so the sky is the same on every
  // screen and size; like the night sky, it thins out downwards.
  static List<_Star> _scatter(
    int seed,
    int count,
    double minSize,
    double maxSize,
  ) {
    final random = math.Random(seed);
    return [
      for (var i = 0; i < count; i++)
        (
          x: random.nextDouble(),
          y: math.pow(random.nextDouble(), 1.6) * 0.62,
          size: minSize + random.nextDouble() * (maxSize - minSize),
          alpha: 0.5 + random.nextDouble() * 0.5,
          phase: random.nextDouble(),
        ),
    ];
  }

  static final _dots = _scatter(11, 64, 0.6, 1.7);
  static final _sparkles = _scatter(23, 20, 3.5, 9);
  static final _octagrams = _scatter(5, 5, 7, 12);

  /// 0..1, [cycles] times per loop.
  static double _wave(double t, double phase, [int cycles = 1]) =>
      0.5 + 0.5 * math.sin(2 * math.pi * (t * cycles + phase));

  @override
  void paint(Canvas canvas, Size size) {
    final t = twinkle.value;
    final unit = 1.r;
    final fill = Paint();

    Offset at(_Star s) => Offset(s.x * size.width, s.y * size.height);

    for (final dot in _dots) {
      fill.color = color.withValues(
        alpha: dot.alpha * (0.45 + 0.55 * _wave(t, dot.phase)),
      );
      canvas.drawCircle(at(dot), dot.size * unit, fill);
    }

    for (final (i, s) in _sparkles.indexed) {
      final glow = _wave(t, s.phase, 1 + i % 2);
      final center = at(s);
      final radius = s.size * unit * (0.6 + 0.4 * glow);

      fill.color = color.withValues(alpha: s.alpha * (0.3 + 0.7 * glow));
      canvas.drawPath(sparklePath(center, radius), fill);
      fill.color = const Color(0xFFFFFFFF).withValues(alpha: 0.85 * glow);
      canvas.drawCircle(center, radius * 0.2, fill);
    }

    // Rub el Hizb outlines turning 45° per loop: the star is symmetric
    // under that turn, so the rotation never visibly restarts.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;
    for (final s in _octagrams) {
      stroke.color = color.withValues(alpha: 0.3 + 0.3 * _wave(t, s.phase));
      final center = at(s);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate((t + s.phase) * math.pi / 4)
        ..drawPath(
          EightPointStar.path(Offset.zero, s.size * unit, inner: 0.77),
          stroke,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DawnStarsPainter oldDelegate) =>
      oldDelegate.twinkle != twinkle || oldDelegate.color != color;
}
