import 'package:equatable/equatable.dart';

enum LivingKind {
  /// A lamp, candle or fire whose light breathes and flickers.
  glow,

  /// Soft shafts of light falling through a window.
  rays,

  /// Fine streaks of rain.
  rain,

  /// A bank of mist drifting slowly sideways.
  mist;

  static LivingKind? from(String? name) => switch (name?.trim().toLowerCase()) {
    'glow' || 'light' || 'lamp' || 'candle' || 'fire' => glow,
    'rays' || 'ray' || 'beams' || 'sunbeams' || 'godrays' => rays,
    'rain' || 'drizzle' => rain,
    'mist' || 'fog' || 'clouds' || 'smoke' => mist,
    _ => null,
  };
}

/// How a [LivingKind.glow] moves.
enum Flicker {
  /// Slow breathing, like an oil lamp or a shaded bulb.
  lamp,

  /// A candle flame: quick small trembles.
  candle,

  /// An open fire: strong and restless.
  fire,

  /// A failing electric bulb: steady, with sudden dips.
  bulb;

  static Flicker from(String? name) => switch (name?.trim().toLowerCase()) {
    'candle' || 'flame' => candle,
    'fire' || 'fireplace' || 'blaze' => fire,
    'bulb' || 'electric' || 'failing' => bulb,
    _ => lamp,
  };
}

/// One moving layer over a background picture. Positions and sizes are
/// fractions of the picture ([x] of its width, [y] of its height, [radius]
/// and [height] of its width and height), so they stay on the lamp or the
/// window however the picture is cropped to the screen.
class LivingLayer extends Equatable {
  final LivingKind kind;
  final double x;
  final double y;

  /// Glow: radius of the light. Mist: unused.
  final double radius;

  /// Mist: thickness of the bank.
  final double height;

  /// Rays: direction the light travels, in degrees (0 = right, 90 = down).
  final double angle;

  /// Rays: angle between the outermost shafts, in degrees.
  final double spread;

  /// Rays: reach, as a fraction of the picture's height.
  final double length;

  /// 0..1: how strong the effect is drawn.
  final double strength;

  /// Mist: drift speed (1 = normal).
  final double speed;

  /// ARGB colour of the light, mist or rain.
  final int color;
  final Flicker flicker;

  /// Rain: the part of the picture it falls in, as `[left, top, right,
  /// bottom]` fractions (e.g. a window); null for the whole picture.
  final List<double>? area;

  const LivingLayer({
    required this.kind,
    this.x = 0.5,
    this.y = 0.5,
    this.radius = 0.15,
    this.height = 0.18,
    this.angle = 45,
    this.spread = 28,
    this.length = 0.75,
    this.strength = 0.6,
    this.speed = 1,
    this.color = 0xFFFFD08A,
    this.flicker = Flicker.lamp,
    this.area,
  });

  @override
  List<Object?> get props => [
    kind, x, y, radius, height, angle, spread, length, strength, speed, color, flicker, area,
  ];
}

/// What moves over one background picture, and the picture's size in
/// pixels (to place the layers as it is cropped by `BoxFit.cover`).
class LivingScenery extends Equatable {
  final double width;
  final double height;
  final List<LivingLayer> layers;

  const LivingScenery({required this.width, required this.height, required this.layers});

  double get aspectRatio => height == 0 ? 0 : width / height;

  @override
  List<Object?> get props => [width, height, layers];
}
