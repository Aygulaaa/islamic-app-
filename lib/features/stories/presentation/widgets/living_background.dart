import 'package:flutter/cupertino.dart';
import 'package:islamic_app/features/stories/domain/entities/living_scenery.dart';
import 'package:islamic_app/features/stories/presentation/widgets/ambient_particles.dart';
import 'package:islamic_app/features/stories/presentation/widgets/living_scenery_layer.dart';

/// A scene's background photo brought to life: new art fades in over the
/// old, the camera drifts slowly over it, its lamps flicker, light and
/// rain and mist move in it ([scenery]), and light particles hang in the
/// air in front of it.
class LivingBackground extends StatelessWidget {
  /// Identifies the art; a new tag fades the new art in.
  final Object tag;
  final Widget image;
  final Ambience ambience;

  /// What moves in this picture; drawn with it, under the same camera.
  final LivingScenery? scenery;

  const LivingBackground({
    super.key,
    required this.tag,
    required this.image,
    this.ambience = Ambience.dust,
    this.scenery,
  });

  @override
  Widget build(BuildContext context) {
    final scenery = this.scenery;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: _SlowDrift(
            child: _CrossFade(
              tag: tag,
              child: scenery == null
                  ? image
                  : Stack(
                      fit: StackFit.expand,
                      children: [image, LivingSceneryLayer(scenery: scenery)],
                    ),
            ),
          ),
        ),
        // A new mood's light fades in as the old one fades out.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 1200),
          child: AmbientParticles(key: ValueKey(ambience), ambience: ambience),
        ),
      ],
    );
  }
}

/// A very slow push-in and sideways pan over the photo, back and forth, the
/// way a camera breathes in a documentary.
class _SlowDrift extends StatefulWidget {
  final Widget child;

  const _SlowDrift({required this.child});

  @override
  State<_SlowDrift> createState() => _SlowDriftState();
}

class _SlowDriftState extends State<_SlowDrift> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );
  late final _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Transform.scale(
          scale: 1.04 + 0.05 * t,
          alignment: Alignment(-0.35 + 0.7 * t, -0.2 + 0.25 * t),
          child: child,
        );
      },
    );
  }
}

/// Fades a new background in over the previous one, which stays underneath
/// until it is covered. Both are keyed by their art, so the picture going
/// under keeps its state (decoded image, lamps and mist mid-motion) instead
/// of being rebuilt from scratch.
class _CrossFade extends StatefulWidget {
  final Object tag;
  final Widget child;

  const _CrossFade({required this.tag, required this.child});

  @override
  State<_CrossFade> createState() => _CrossFadeState();
}

class _CrossFadeState extends State<_CrossFade> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  )..addStatusListener(_dropPreviousWhenDone);
  late final _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);

  /// The background from before the current fade, kept underneath.
  (Object, Widget)? _previous;

  void _dropPreviousWhenDone(AnimationStatus status) {
    if (status == AnimationStatus.completed && _previous != null) {
      setState(() => _previous = null);
    }
  }

  @override
  void didUpdateWidget(_CrossFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tag != oldWidget.tag) {
      _previous = (oldWidget.tag, oldWidget.child);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (previous != null)
          FadeTransition(key: ValueKey(previous.$1), opacity: kAlwaysCompleteAnimation, child: previous.$2),
        FadeTransition(key: ValueKey(widget.tag), opacity: _fade, child: widget.child),
      ],
    );
  }
}
