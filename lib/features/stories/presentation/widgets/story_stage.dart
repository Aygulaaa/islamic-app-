import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

/// Where each side's figure stands, as a share of the screen's width.
const _centers = {StageSide.left: 0.3, StageSide.right: 0.7};

/// A sprite's width as a share of the screen's width (the figure itself is
/// about half of it, so two stand side by side, overlapping a little).
const _slotWidth = 1.1;

/// Sprites' width ÷ height (portrait art, ≈ 2:3).
const _spriteAspect = 0.67;

/// The share of a sprite's height above the bottom of the screen.
const _shown = 0.8;

/// The most of the screen's height the stage takes, so on a tablet or a
/// short phone the heads stay clear of the top bar.
const _maxStageShare = 0.72;

/// The characters of the scene, standing on the dialogue card: the main
/// character on the left, whoever she talks with on the right (see
/// [StageCast]). The one talking is lit and in front, breathing gently;
/// the one listening steps back into shadow. While the narrator speaks or
/// a choice waits, everyone stays, half lit. Figures fade in from their
/// side, cross the stage when they change sides, and all step out for a
/// title card or the chapter's end ([visible] false).
///
/// Only the top four fifths of a figure show; the rest runs below the
/// screen, behind the card.
class StoryStage extends StatefulWidget {
  final StageCast cast;
  final bool visible;

  /// The art of [figure] with [expression]; null while it is downloading.
  final ArtSource? Function(String figure, String? expression) artOf;

  /// Drawn for a figure whose art is missing.
  final Widget Function(String figure) fallbackOf;

  /// Changes when the main character's outfit does, to cross-fade it.
  final Object? look;

  const StoryStage({
    super.key,
    required this.cast,
    required this.visible,
    required this.artOf,
    required this.fallbackOf,
    this.look,
  });

  /// Height of the stage on a [screen].
  static double heightFor(Size screen) => spriteWidthFor(screen) / _spriteAspect * _shown;

  /// Width a sprite is drawn at on a [screen].
  static double spriteWidthFor(Size screen) => math.min(
    screen.width * _slotWidth,
    screen.height * _maxStageShare / _shown * _spriteAspect,
  );

  @override
  State<StoryStage> createState() => _StoryStageState();
}

class _StoryStageState extends State<StoryStage> with SingleTickerProviderStateMixin {
  /// Everyone drawn: the cast, and those still fading out after leaving it.
  final _sides = <String, StageSide>{};
  final _leaving = <String>{};

  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void initState() {
    super.initState();
    _take(widget.cast);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat();
    }
  }

  @override
  void didUpdateWidget(StoryStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cast != widget.cast) _take(widget.cast);
  }

  void _take(StageCast cast) {
    final onStage = {
      if (cast.left != null) cast.left!: StageSide.left,
      if (cast.right != null) cast.right!: StageSide.right,
    };
    for (final figure in _sides.keys) {
      if (!onStage.containsKey(figure)) _leaving.add(figure);
    }
    _leaving.removeAll(onStage.keys);
    _sides.addAll(onStage);
  }

  void _gone(String figure) {
    if (!_leaving.contains(figure)) return;
    setState(() {
      _leaving.remove(figure);
      _sides.remove(figure);
    });
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cast = widget.cast;
    // Those leaving at the back, the listener next, the speaker in front.
    final order = _sides.keys.toList()
      ..sort((a, b) => _depth(a, cast).compareTo(_depth(b, cast)));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fullHeight = constraints.maxHeight / _shown;
        final slot = fullHeight * _spriteAspect;
        return ClipRect(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (final figure in order)
                AnimatedPositioned(
                  key: ValueKey(figure),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeInOutCubic,
                  left: width * _centers[_sides[figure]]! - slot / 2,
                  top: 0,
                  width: slot,
                  height: fullHeight,
                  child: _StageFigure(
                    side: _sides[figure]!,
                    shown: widget.visible && !_leaving.contains(figure),
                    speaking: widget.visible && cast.speaker == figure,
                    // Nobody talking: everyone half lit, not in shadow.
                    shade: cast.speaker == null ? 0.78 : 0.55,
                    breath: _breath,
                    onGone: () => _gone(figure),
                    child: AnimatedSwitcher(
                      // A new outfit or face cross-fades.
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeInOut,
                      switchOutCurve: Curves.easeInOut,
                      child: _Sprite(
                        key: ValueKey((figure, cast.expressions[figure], widget.look)),
                        source: widget.artOf(figure, cast.expressions[figure]),
                        fallback: widget.fallbackOf(figure),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  int _depth(String figure, StageCast cast) => _leaving.contains(figure)
      ? 0
      : figure == cast.speaker
      ? 2
      : 1;
}

/// One figure's presence (fade and a short slide in from its side), its
/// light (lit when speaking, in shadow when listening) and its breathing.
class _StageFigure extends StatefulWidget {
  final StageSide side;
  final bool shown;
  final bool speaking;

  /// How dark the figure is while not speaking (1 = fully lit).
  final double shade;
  final Animation<double> breath;
  final VoidCallback onGone;
  final Widget child;

  const _StageFigure({
    required this.side,
    required this.shown,
    required this.speaking,
    required this.shade,
    required this.breath,
    required this.onGone,
    required this.child,
  });

  @override
  State<_StageFigure> createState() => _StageFigureState();
}

class _StageFigureState extends State<_StageFigure> with SingleTickerProviderStateMixin {
  late final _presence = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 420),
  )..addStatusListener((status) {
      if (status == AnimationStatus.dismissed) widget.onGone();
    });
  late final _curve = CurvedAnimation(parent: _presence, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);

  @override
  void initState() {
    super.initState();
    if (widget.shown) _presence.forward();
  }

  @override
  void didUpdateWidget(_StageFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown != oldWidget.shown) {
      widget.shown ? _presence.forward() : _presence.reverse();
    }
  }

  @override
  void dispose() {
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.side == StageSide.left ? -1.0 : 1.0;
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: FractionalTranslation(translation: Offset(from * 0.03 * (1 - t), 0), child: child),
        );
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.speaking ? 1 : 0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        builder: (context, lit, child) {
          // Listening: a step back, into shadow.
          final shade = widget.shade + (1 - widget.shade) * lit;
          return Transform.scale(
            scale: 0.95 + 0.05 * lit,
            alignment: Alignment.bottomCenter,
            child: ColorFiltered(
              colorFilter: ColorFilter.matrix([
                shade, 0, 0, 0, 0,
                0, shade, 0, 0, 0,
                0, 0, shade, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: lit == 0 ? child : _Breathing(breath: widget.breath, amount: lit, child: child!),
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// A barely visible rise and fall, so the one talking looks alive.
class _Breathing extends StatelessWidget {
  final Animation<double> breath;
  final double amount;
  final Widget child;

  const _Breathing({required this.breath, required this.amount, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: breath,
      builder: (context, child) => Transform.scale(
        scaleY: 1 + 0.006 * amount * math.sin(2 * math.pi * breath.value),
        alignment: Alignment.bottomCenter,
        child: child,
      ),
      child: child,
    );
  }
}

class _Sprite extends StatelessWidget {
  final ArtSource? source;
  final Widget fallback;

  const _Sprite({super.key, required this.source, required this.fallback});

  @override
  Widget build(BuildContext context) {
    return StoryArtImage(
      source: source,
      fit: BoxFit.contain,
      alignment: Alignment.topCenter,
      fallback: fallback,
    );
  }
}
