import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';

/// Colours of the story card, from the app theme: frosted warm paper by
/// day, frosted night glass by night, with the app's accent for the name
/// tag and the main button.
class StoryFramePalette {
  final Color fillTop;
  final Color fill;

  /// Hairline around the card and the options.
  final Color edge;

  /// The light catching the card's top edge.
  final Color highlight;
  final Color shadow;
  final Color tag;
  final Color tagText;
  final Color accent;

  /// Gold of the title cards between parts.
  final Color gold;
  final Color option;
  final Color text;
  final Color textSoft;

  const StoryFramePalette._({
    required this.fillTop,
    required this.fill,
    required this.edge,
    required this.highlight,
    required this.shadow,
    required this.tag,
    required this.tagText,
    required this.accent,
    required this.gold,
    required this.option,
    required this.text,
    required this.textSoft,
  });

  factory StoryFramePalette.of(AppColors colors) => colors.isDark
      ? StoryFramePalette._(
          fillTop: const Color(0xE0262D33),
          fill: const Color(0xD9171C21),
          edge: colors.ink.withValues(alpha: 0.12),
          highlight: const Color(0x1FFFFFFF),
          shadow: const Color(0x66000000),
          tag: colors.accent,
          tagText: colors.onAccent,
          accent: colors.accent,
          gold: const Color(0xFFD3B46C),
          option: const Color(0xF2222930),
          text: colors.ink,
          textSoft: colors.inkSoft,
        )
      : StoryFramePalette._(
          fillTop: const Color(0xF2FFFFFF),
          fill: const Color(0xE6FCF6EE),
          edge: colors.ink.withValues(alpha: 0.10),
          highlight: const Color(0xCCFFFFFF),
          shadow: const Color(0x40000000),
          tag: colors.accent,
          tagText: colors.onAccent,
          accent: colors.accent,
          gold: const Color(0xFFB48638),
          option: const Color(0xF7FFFDF8),
          text: colors.ink,
          textSoft: colors.inkSoft,
        );
}

enum StoryFrameKind {
  /// A character speaks: their name tag sits on the top edge, on their side.
  speech,

  /// The narrator: a small star on the top edge.
  narration,

  /// An inner thought: thought bubbles rise from the thinker's side.
  thought,

  /// A question with options, or the chapter end.
  panel,
}

/// The card every story beat is shown in: frosted glass over the scene
/// (the picture shows through, softly blurred), rounded corners, a hairline
/// edge with light along the top, and a name tag, a star or thought bubbles
/// on the top edge. [side] is where the speaker stands, so the tag and the
/// bubbles point at them.
class StoryFrame extends StatelessWidget {
  static const _radius = 24.0;

  final StoryFrameKind kind;
  final String? name;
  final StageSide side;
  final Widget child;

  const StoryFrame({
    super.key,
    required this.kind,
    required this.child,
    this.name,
    this.side = StageSide.left,
  });

  @override
  Widget build(BuildContext context) {
    final palette = StoryFramePalette.of(context.colors);
    final hasName = kind == StoryFrameKind.speech && (name?.isNotEmpty ?? false);
    final left = side == StageSide.left;
    final radius = BorderRadius.circular(_radius.r);

    return Padding(
      // Room above the card for the tag, star or bubbles.
      padding: EdgeInsets.only(top: kind == StoryFrameKind.thought ? 24.h : 14.h),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(color: palette.shadow, blurRadius: 28, offset: const Offset(0, 10)),
                ],
              ),
            ),
          ),
          ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [palette.fillTop, palette.fill],
                  ),
                  border: Border.all(color: palette.edge),
                ),
                child: CustomPaint(
                  foregroundPainter: _TopLightPainter(palette.highlight, _radius.r),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(22.w, hasName ? 26.h : 22.h, 22.w, 16.h),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
          if (hasName)
            Positioned(
              top: -13.h,
              left: left ? 18.w : null,
              right: left ? null : 18.w,
              child: _NameTag(name: name!, palette: palette),
            ),
          if (kind == StoryFrameKind.narration)
            Positioned(
              top: -9.r,
              left: 0,
              right: 0,
              child: Center(child: _StarBadge(palette: palette)),
            ),
          if (kind == StoryFrameKind.thought)
            Positioned(
              top: -22.h,
              left: left ? 26.w : null,
              right: left ? null : 26.w,
              child: _ThoughtBubbles(palette: palette, mirrored: !left),
            ),
        ],
      ),
    );
  }
}

/// A thin line of light just inside the card's top edge, fading out towards
/// the corners, like light on the rim of glass.
class _TopLightPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _TopLightPainter(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final y = 1.0;
    canvas.drawLine(
      Offset(radius * 0.6, y),
      Offset(size.width - radius * 0.6, y),
      Paint()
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          Offset(radius * 0.6, y),
          Offset(size.width - radius * 0.6, y),
          [color.withValues(alpha: 0), color, color.withValues(alpha: 0)],
          [0, 0.5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_TopLightPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// The speaker's name on an accent pill across the card's top edge.
class _NameTag extends StatelessWidget {
  final String name;
  final StoryFramePalette palette;

  const _NameTag({required this.name, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 6.h, 14.w, 6.h),
      decoration: BoxDecoration(
        color: palette.tag,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EightPointStar(size: 10.r, strokeWidth: 1, color: palette.tagText.withValues(alpha: 0.85)),
          SizedBox(width: 7.w),
          Text(
            name.toUpperCase(),
            style: context.text.label.copyWith(
              color: palette.tagText,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5.sp,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// The narrator's mark: a small star in a glass circle on the top edge.
class _StarBadge extends StatelessWidget {
  final StoryFramePalette palette;

  const _StarBadge({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.r,
      height: 20.r,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.fillTop.withValues(alpha: 1),
        shape: BoxShape.circle,
        border: Border.all(color: palette.edge),
      ),
      child: EightPointStar(size: 11.r, strokeWidth: 1, color: palette.accent),
    );
  }
}

/// Two little bubbles rising from the card towards the thinker.
class _ThoughtBubbles extends StatelessWidget {
  final StoryFramePalette palette;
  final bool mirrored;

  const _ThoughtBubbles({required this.palette, required this.mirrored});

  @override
  Widget build(BuildContext context) {
    Widget bubble(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.fillTop.withValues(alpha: 0.95),
        shape: BoxShape.circle,
        border: Border.all(color: palette.edge),
        boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
    );
    final small = Padding(padding: EdgeInsets.only(bottom: 10.h), child: bubble(7.r));
    final big = Padding(padding: EdgeInsets.only(top: 9.h), child: bubble(12.r));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: mirrored ? [big, SizedBox(width: 3.w), small] : [small, SizedBox(width: 3.w), big],
    );
  }
}

/// A small chevron in the accent colour that gently bobs: "tap to go on".
class StoryContinueMark extends StatefulWidget {
  /// Colour of the mark; the card's accent when null.
  final Color? color;

  const StoryContinueMark({super.key, this.color});

  @override
  State<StoryContinueMark> createState() => _StoryContinueMarkState();
}

class _StoryContinueMarkState extends State<StoryContinueMark> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final _bob = CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine);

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
    final color = widget.color ?? StoryFramePalette.of(context.colors).accent;
    return Semantics(
      label: 'Tap to continue',
      child: AnimatedBuilder(
        animation: _bob,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 3 * _bob.value),
          child: child,
        ),
        child: CustomPaint(size: Size(14.r, 10.r), painter: _ChevronPainter(color)),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  final Color color;

  const _ChevronPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.1, h * 0.2)
        ..lineTo(w * 0.5, h * 0.8)
        ..lineTo(w * 0.9, h * 0.2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter oldDelegate) => oldDelegate.color != color;
}

/// One answer of a question: a rounded option with a hairline edge and a
/// small star. Locked answers dim and show their hint. [primary] fills it
/// with the accent, like the app's main buttons (e.g. "Next chapter").
class StoryChoiceBanner extends StatelessWidget {
  final String label;
  final bool enabled;
  final String? lockHint;
  final VoidCallback onPressed;
  final bool primary;

  /// Shows a spinner in place of the label.
  final bool busy;

  const StoryChoiceBanner({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.lockHint,
    this.primary = false,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = StoryFramePalette.of(context.colors);
    final hint = lockHint;
    final textColor = !enabled
        ? palette.textSoft
        : primary
        ? palette.tagText
        : palette.text;
    final starColor = primary ? palette.tagText : palette.accent;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: 0.65,
      onPressed: enabled && !busy ? onPressed : null,
      child: Container(
        constraints: BoxConstraints(minHeight: 50.h),
        padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 12.h),
        decoration: BoxDecoration(
          color: primary
              ? palette.tag
              : enabled
              ? palette.option
              : palette.option.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(18.r),
          border: primary ? null : Border.all(color: palette.edge),
          boxShadow: enabled
              ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, 3))]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (enabled) ...[
                  EightPointStar(size: 11.r, color: starColor, strokeWidth: 1),
                  SizedBox(width: 10.w),
                ] else ...[
                  Icon(CupertinoIcons.lock, size: 13.r, color: palette.textSoft),
                  SizedBox(width: 8.w),
                ],
                Flexible(
                  child: busy
                      ? CupertinoActivityIndicator(color: textColor)
                      : Text(
                          label,
                          textAlign: TextAlign.center,
                          style: context.text.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: textColor,
                            height: 1.3,
                          ),
                        ),
                ),
              ],
            ),
            if (!enabled && hint != null && hint.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(hint, textAlign: TextAlign.center, style: context.text.caption),
            ],
          ],
        ),
      ),
    );
  }
}
