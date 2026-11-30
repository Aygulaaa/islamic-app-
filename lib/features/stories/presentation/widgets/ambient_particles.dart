import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:islamic_app/core/widgets/sparkle.dart';

/// The light that hangs in a scene's air, chosen per scene in the chapter
/// document with `"ambience"`.
enum Ambience {
  /// Fine warm dust drifting up through window light. The default.
  dust,

  /// Slow golden glitter and frequent glints: dreams, night skies, water.
  dream,

  /// Small orange sparks rising from a lamp or a fire.
  embers,

  /// A few soft lights wandering and blinking.
  fireflies,
  none;

  static Ambience from(String? name) =>
      switch (name?.trim().toLowerCase()) {
        'dream' || 'stars' || 'sparkle' || 'sparkles' || 'glints' || 'magic' => dream,
        'embers' || 'ember' || 'fire' || 'lamp' || 'candle' || 'sparks' => embers,
        'fireflies' || 'firefly' || 'night' || 'garden' => fireflies,
        'none' || 'off' || 'clear' || 'false' => none,
        _ => dust,
      };
}

/// One depth layer of motes. Sizes are the drawn glow's diameter and speeds
/// are in logical pixels (per second) on a 390-wide screen.
class _Layer {
  final int count;
  final double minSize;
  final double maxSize;
  final double minSpeed;
  final double maxSpeed;
  final double minLife;
  final double maxLife;

  /// Peak opacity.
  final double brightness;

  const _Layer({
    required this.count,
    required this.minSize,
    required this.maxSize,
    required this.minSpeed,
    required this.maxSpeed,
    this.minLife = 5,
    this.maxLife = 9,
    this.brightness = 0.7,
  });
}

class _Preset {
  final Color color;

  /// Which way the motes drift (normalised when used).
  final Offset direction;

  /// Sideways sway, in logical pixels.
  final double sway;

  /// Twinkles per second, and how deep they dim (0..1).
  final double twinkle;
  final double twinkleDepth;
  final List<_Layer> layers;
  final int glints;
  final double glintSize;
  final Color glintColor;

  const _Preset({
    required this.color,
    required this.direction,
    required this.layers,
    this.sway = 4,
    this.twinkle = 0.4,
    this.twinkleDepth = 0.45,
    this.glints = 0,
    this.glintSize = 9,
    this.glintColor = const Color(0xFFFFFFFF),
  });

  static const presets = {
    Ambience.dust: _Preset(
      color: Color(0xFFFFF2DA),
      direction: Offset(0.15, -1),
      layers: [
        _Layer(count: 38, minSize: 2.5, maxSize: 4.5, minSpeed: 3, maxSpeed: 8, brightness: 0.75),
        _Layer(count: 10, minSize: 5, maxSize: 8, minSpeed: 7, maxSpeed: 13, minLife: 4, maxLife: 7, brightness: 0.55),
      ],
      glints: 3,
      glintSize: 10,
    ),
    Ambience.dream: _Preset(
      color: Color(0xFFFFE2A0),
      direction: Offset(0.35, -0.7),
      sway: 6,
      layers: [
        _Layer(count: 48, minSize: 2.5, maxSize: 4.5, minSpeed: 2, maxSpeed: 6, minLife: 6, maxLife: 11, brightness: 0.85),
        _Layer(count: 10, minSize: 5, maxSize: 7.5, minSpeed: 4, maxSpeed: 9, minLife: 5, maxLife: 9, brightness: 0.6),
      ],
      glints: 9,
      glintSize: 12,
      glintColor: Color(0xFFFFF5DC),
    ),
    Ambience.embers: _Preset(
      color: Color(0xFFFFAE62),
      direction: Offset(0.08, -1),
      sway: 5,
      twinkle: 2.2,
      twinkleDepth: 0.6,
      layers: [
        _Layer(count: 26, minSize: 2.5, maxSize: 5, minSpeed: 22, maxSpeed: 48, minLife: 2, maxLife: 4.5, brightness: 0.9),
      ],
      glints: 1,
      glintSize: 8,
      glintColor: Color(0xFFFFD9A8),
    ),
    Ambience.fireflies: _Preset(
      color: Color(0xFFE6F59A),
      direction: Offset(0, -0.2),
      sway: 14,
      twinkle: 0.35,
      twinkleDepth: 0.85,
      layers: [
        _Layer(count: 12, minSize: 6, maxSize: 9, minSpeed: 2, maxSpeed: 6, minLife: 5, maxLife: 9, brightness: 0.85),
      ],
    ),
  };
}

/// Fine particles of light drifting over a photo, with an occasional glint,
/// so a still background feels like a real place: the technique of
/// visual-novel apps such as Romance Club.
///
/// - Two small sprites (a soft dot and a thin four-point star) are drawn once
///   into an atlas; every frame is one `drawAtlas` call, like a game engine's
///   sprite batch, so dozens of particles cost almost nothing.
/// - Each particle lives a few seconds: it fades in, drifts, fades out and is
///   born again somewhere else, instead of looping round the screen.
/// - Additive blending, so particles brighten the photo the way light does.
///
/// Motion runs on elapsed time and stops when the system asks for reduced
/// motion.
class AmbientParticles extends StatefulWidget {
  final Ambience ambience;

  const AmbientParticles({super.key, this.ambience = Ambience.dust});

  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles>
    with SingleTickerProviderStateMixin {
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
    final preset = _Preset.presets[widget.ambience];
    if (preset == null) return const SizedBox.expand();

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          willChange: true,
          painter: _ParticlesPainter(seconds: _seconds, preset: preset, seed: widget.ambience.index),
        ),
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  final ValueListenable<double> seconds;
  final _Preset preset;
  final int seed;

  _ParticlesPainter({required this.seconds, required this.preset, required this.seed})
    : super(repaint: seconds);

  // ---- Sprite atlas: [soft dot | four-point star], 64 px each. ----

  static const _cell = 64.0;
  static const _dot = Rect.fromLTWH(0, 0, _cell, _cell);
  static const _star = Rect.fromLTWH(_cell, 0, _cell, _cell);
  static ui.Image? _atlas;

  static ui.Image _sprites() => _atlas ??= _drawSprites();

  static ui.Image _drawSprites() {
    const white = Color(0xFFFFFFFF);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // A bright pinpoint with a soft falloff.
    const dot = Offset(_cell / 2, _cell / 2);
    canvas.drawCircle(
      dot,
      _cell / 2,
      Paint()
        ..shader = ui.Gradient.radial(
          dot,
          _cell / 2,
          [white, white.withValues(alpha: 0.85), white.withValues(alpha: 0.25), white.withValues(alpha: 0)],
          [0, 0.16, 0.4, 1],
        ),
    );

    // A thin four-point star with a small halo and a hot core.
    const star = Offset(_cell * 1.5, _cell / 2);
    canvas
      ..drawCircle(
        star,
        _cell / 2,
        Paint()
          ..shader = ui.Gradient.radial(
            star,
            _cell / 2,
            [white.withValues(alpha: 0.4), white.withValues(alpha: 0)],
            [0, 0.6],
          ),
      )
      ..drawPath(sparklePath(star, _cell / 2 - 1, pinch: 0.07), Paint()..color = white)
      ..drawCircle(star, 3, Paint()..color = white);

    return recorder.endRecording().toImageSync(_cell.toInt() * 2, _cell.toInt());
  }

  // ---- Deterministic randomness, so nothing is stored between frames. ----

  /// A stable pseudo-random number in [0, 1) for the pair ([a], [b]).
  static double _noise(int a, int b) {
    var h = (a * 374761393 + b * 668265263) & 0x7fffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
    return ((h ^ (h >> 16)) & 0xffffff) / 0x1000000;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final unit = size.shortestSide / 390;
    final direction = preset.direction / preset.direction.distance;
    final across = Offset(-direction.dy, direction.dx);

    final transforms = <RSTransform>[];
    final rects = <Rect>[];
    final colors = <Color>[];

    var id = seed * 1000;
    for (final layer in preset.layers) {
      for (var i = 0; i < layer.count; i++, id++) {
        final life = _lerp(layer.minLife, layer.maxLife, _noise(id, 1));
        final clock = t + _noise(id, 2) * life;
        final generation = (clock / life).floor();
        final age = clock - generation * life;
        final progress = age / life;

        // Born somewhere new every generation.
        final start = Offset(
          _noise(id * 7 + generation, 3) * size.width,
          _noise(id * 13 + generation, 4) * size.height,
        );
        final speed = _lerp(layer.minSpeed, layer.maxSpeed, _noise(id, 5)) * unit;
        final phase = _noise(id, 6);
        final position = start +
            direction * (speed * age) +
            across * (math.sin(2 * math.pi * (age * 0.15 + phase)) * preset.sway * unit);

        final fade = math.pow(math.sin(math.pi * progress), 1.5).toDouble();
        final twinkle = 1 -
            preset.twinkleDepth *
                (0.5 + 0.5 * math.sin(2 * math.pi * (t * preset.twinkle * (0.6 + phase) + phase)));
        final alpha = layer.brightness * fade * twinkle;
        if (alpha < 0.01) continue;

        final diameter = _lerp(layer.minSize, layer.maxSize, _noise(id, 7)) * unit;
        transforms.add(RSTransform.fromComponents(
          rotation: 0,
          scale: diameter / _cell,
          anchorX: _cell / 2,
          anchorY: _cell / 2,
          translateX: position.dx,
          translateY: position.dy,
        ));
        rects.add(_dot);
        colors.add(preset.color.withValues(alpha: alpha));
      }
    }

    // Glints: a quick flash, now here, now there.
    for (var i = 0; i < preset.glints; i++, id++) {
      final life = _lerp(2.5, 6, _noise(id, 1));
      final clock = t + _noise(id, 2) * life;
      final generation = (clock / life).floor();
      final flash = (clock - generation * life) / (life * 0.2);
      if (flash >= 1) continue;

      final strength = math.pow(math.sin(math.pi * flash), 3).toDouble();
      final diameter = preset.glintSize * _lerp(0.6, 1, _noise(id * 3 + generation, 5)) * unit;
      transforms.add(RSTransform.fromComponents(
        rotation: (_noise(id, 6) - 0.5) * 0.6 + flash * 0.5,
        scale: diameter * (0.5 + 0.5 * strength) / _cell,
        anchorX: _cell / 2,
        anchorY: _cell / 2,
        translateX: _noise(id * 7 + generation, 3) * size.width,
        translateY: _noise(id * 13 + generation, 4) * size.height * 0.8,
      ));
      rects.add(_star);
      colors.add(preset.glintColor.withValues(alpha: 0.95 * strength));
    }

    if (transforms.isEmpty) return;
    canvas.drawAtlas(
      _sprites(),
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_ParticlesPainter oldDelegate) =>
      oldDelegate.preset != preset || oldDelegate.seconds != seconds;
}
