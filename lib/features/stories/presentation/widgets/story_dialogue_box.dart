import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_frame.dart';

/// The story's text card, one widget for every beat, each in its own frame
/// (see [StoryFrame]): a character's line under their name tag (on the side
/// they stand), narration centred under a small star, an inner thought with
/// bubbles rising to the thinker, a question with its options, and the
/// chapter-end slot.
class StoryDialogueBox extends StatelessWidget {
  final String text;
  final LineKind kind;
  final String? speakerName;
  final String? source;

  /// Where the speaker stands on the stage.
  final StageSide side;
  final List<StoryChoice> choices;
  final bool Function(StoryChoice choice) isUsable;
  final void Function(StoryChoice choice) onChoose;
  final Widget? ending;

  const StoryDialogueBox({
    super.key,
    required this.text,
    this.kind = LineKind.narration,
    this.speakerName,
    this.source,
    this.side = StageSide.left,
    this.choices = const [],
    required this.isUsable,
    required this.onChoose,
    this.ending,
  });

  @override
  Widget build(BuildContext context) {
    if (ending != null) {
      return StoryFrame(kind: StoryFrameKind.panel, child: ending!);
    }
    if (choices.isNotEmpty) return _question(context);

    final palette = StoryFramePalette.of(context.colors);
    final speech = kind == LineKind.dialogue && speakerName != null;
    final frame = switch (kind) {
      _ when speech => StoryFrameKind.speech,
      LineKind.thought => StoryFrameKind.thought,
      _ => StoryFrameKind.narration,
    };
    final align = frame == StoryFrameKind.narration
        ? TextAlign.center
        : TextAlign.start;

    return StoryFrame(
      kind: frame,
      name: speech ? speakerName : null,
      side: side,
      child: Column(
        crossAxisAlignment: frame == StoryFrameKind.narration
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: align,
            style: context.text.reading.copyWith(
              fontSize: 17.sp,
              height: 1.55,
              color: kind == LineKind.thought ? palette.text.withValues(alpha: 0.82) : palette.text,
              fontStyle: speech ? null : FontStyle.italic,
            ),
          ),
          if (source != null && source!.isNotEmpty) ...[
            SizedBox(height: 10.h),
            _Source(source: source!, palette: palette),
          ],
          SizedBox(height: 4.h),
          const Align(
            alignment: Alignment.centerRight,
            child: StoryContinueMark(),
          ),
        ],
      ),
    );
  }

  Widget _question(BuildContext context) {
    final palette = StoryFramePalette.of(context.colors);

    return StoryFrame(
      kind: StoryFrameKind.panel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (text.isNotEmpty) ...[
            Text(
              text,
              textAlign: TextAlign.center,
              style: context.text.title.copyWith(
                fontSize: 21.sp,
                color: palette.text,
              ),
            ),
            SizedBox(height: 16.h),
          ],
          for (final (i, choice) in choices.indexed) ...[
            if (i > 0) SizedBox(height: 10.h),
            _Staggered(
              index: i,
              child: StoryChoiceBanner(
                label: choice.text,
                enabled: isUsable(choice),
                lockHint: choice.lockHint,
                onPressed: () => onChoose(choice),
              ),
            ),
          ],
          SizedBox(height: 4.h),
        ],
      ),
    );
  }
}

/// The citation under a line (e.g. "Quran 28:7"), between two thin rules.
class _Source extends StatelessWidget {
  final String source;
  final StoryFramePalette palette;

  const _Source({required this.source, required this.palette});

  @override
  Widget build(BuildContext context) {
    final rule = Container(
      width: 18.w,
      height: 0.8,
      color: palette.accent.withValues(alpha: 0.6),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        rule,
        SizedBox(width: 8.w),
        Flexible(
          child: Text(
            source,
            style: context.text.caption.copyWith(
              color: palette.accent,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        rule,
      ],
    );
  }
}

/// Options rise in one after another.
class _Staggered extends StatelessWidget {
  final int index;
  final Widget child;

  const _Staggered({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + 90 * index),
      curve: Interval(
        index * 0.15 / (1 + index * 0.15),
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
