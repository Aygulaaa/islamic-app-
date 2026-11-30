import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/stories/domain/engine/story_engine.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_bundle.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/usecases/save_chapter_result.dart';
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart';
import 'package:islamic_app/features/stories/presentation/pages/chapter_loading_page.dart';
import 'package:islamic_app/features/stories/presentation/pages/outfit_picker_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/chapter_session_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_reader_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/ambient_particles.dart';
import 'package:islamic_app/features/stories/presentation/widgets/hanger_icon.dart';
import 'package:islamic_app/features/stories/presentation/widgets/living_background.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_dialogue_box.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_frame.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_stage.dart';

const _white = Color(0xFFFFFFFF);

/// Plays a prepared chapter full screen. The art of the first scenes is on
/// the phone when it opens (see `ChapterLoadingPage`) and the rest lands
/// while the reader reads, nearest scenes first; the next scenes' pictures
/// are decoded ahead, so taps don't wait.
class StoryReaderPage extends StatelessWidget {
  final ChapterBundle bundle;
  final ChapterEntry entry;

  const StoryReaderPage({super.key, required this.bundle, this.entry = const ChapterEntry()});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StoryReaderCubit(
        bundle,
        sceneId: entry.sceneId,
        step: entry.step,
        values: entry.values,
        startValues: entry.startValues,
      ),
      child: const _ReaderView(),
    );
  }
}

class _ReaderView extends StatefulWidget {
  const _ReaderView();

  @override
  State<_ReaderView> createState() => _ReaderViewState();
}

class _ReaderViewState extends State<_ReaderView> {
  /// True while the run is being saved, so the end buttons can't fire twice.
  bool _busy = false;

  late final StoryReaderCubit _reader = context.read<StoryReaderCubit>();
  ChapterBundle get _bundle => _reader.bundle;

  /// Art landing after the reader opened.
  late final StreamSubscription<String> _arrivals;

  /// The background on screen: kept up while the next one is still on its
  /// way, rather than flashing the stand-in.
  ArtSource? _shownArt;
  String? _shownKey;

  @override
  void initState() {
    super.initState();
    _saveBookmark(_reader.state);
    _arrivals = _bundle.art.arrivals.listen((_) {
      if (!mounted) return;
      setState(() {});
      _decodeAhead(_reader.state);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _decodeAhead(_reader.state);
    });
  }

  @override
  void dispose() {
    _arrivals.cancel();
    // Stops whatever is still downloading for this chapter.
    _bundle.art.dispose();
    super.dispose();
  }

  /// Decodes the pictures of this scene and of the scenes it leads to, so
  /// each shows the moment it is needed.
  void _decodeAhead(ReaderState state) {
    final script = _bundle.script;
    final screen = MediaQuery.sizeOf(context);
    final width = screen.width;
    final spriteWidth = StoryStage.spriteWidthFor(screen);
    final outfit = context.read<WardrobeCubit>().outfitFor(_bundle.story)?.id;
    for (final id in {state.sceneId, ...script.nextScenes(state.sceneId)}) {
      final scene = script.scenes[id];
      if (scene == null) continue;
      final background = _bundle.background(script.backgroundOf(scene));
      if (background != null) StoryArtImage.precache(context, background, width);
      for (final step in scene.steps.whereType<LineStep>()) {
        final art = _bundle.background(step.background);
        if (art != null) StoryArtImage.precache(context, art, width);
        final figure = _bundle.figureOf(step);
        final sprite = _bundle.sprite(figure, expression: step.expression, outfit: outfit);
        if (sprite != null) StoryArtImage.precache(context, sprite, spriteWidth);
      }
    }
  }

  /// After every beat, so closing the app never loses the place.
  void _saveBookmark(ReaderState state) {
    final progress = context.read<StoryProgressCubit>();
    final stop = state.stop;
    if (stop is ChapterEndStop) {
      progress.completeChapter(
        _bundle.story,
        _bundle.chapterIndex,
        values: state.values,
        nextScene: stop.nextScene,
      );
    } else {
      progress.saveBeat(
        _bundle.story.id,
        chapter: _bundle.chapterIndex,
        sceneId: state.sceneId,
        step: state.step,
        values: state.values,
      );
    }
  }

  void _choose(StoryChoice choice) {
    if (!_reader.isAvailable(choice)) return;
    context.read<ChapterSessionCubit>().recordChoice(
      _bundle.story.id,
      chapter: _bundle.chapterIndex,
      sceneId: _reader.state.sceneId,
      label: choice.text,
      next: choice.next,
    );
    _reader.choose(choice);
  }

  void _replay() {
    context.read<ChapterSessionCubit>().replay(_bundle.story.id, chapter: _bundle.chapterIndex);
    _reader.replay();
  }

  /// Sends the session's choices and final variables to Supabase; offline,
  /// the session stays on the phone and goes with the next chapter's end.
  Future<void> _saveRun(ChapterEndStop stop) async {
    final sessions = context.read<ChapterSessionCubit>();
    final storyId = _bundle.story.id;
    final saved = await sl<SaveChapterResult>()(
      sessions.result(
        storyId,
        chapter: _bundle.chapterIndex,
        values: _reader.state.values,
        ending: stop.endingId.isEmpty ? null : stop.endingId,
      ),
    );
    if (saved) await sessions.clear(storyId);
  }

  Future<void> _continue(ChapterEndStop stop) async {
    setState(() => _busy = true);
    await _saveRun(stop);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      ChapterLoadingPage.route(
        _bundle.story,
        _bundle.chapterIndex + 1,
        ChapterEntry(
          sceneId: stop.nextScene,
          values: _reader.state.values,
          startValues: _reader.state.values,
        ),
      ),
    );
  }

  /// Done for now: the run is saved and the story's downloads leave the phone.
  Future<void> _finish(ChapterEndStop stop) async {
    setState(() => _busy = true);
    await _saveRun(stop);
    await sl<ReleaseStoryAssets>()(_bundle.story.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final story = _bundle.story;
    // What the main character wears; a change in the wardrobe shows at once.
    final outfit = context.select((WardrobeCubit c) => c.outfitFor(story)?.id);

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFF000000),
      child: BlocConsumer<StoryReaderCubit, ReaderState>(
        listenWhen: (previous, current) => previous.beatKey != current.beatKey,
        listener: (_, state) {
          _saveBookmark(state);
          _decodeAhead(state);
        },
        builder: (context, state) {
          final stop = state.stop;
          final line = stop is LineStop ? stop.step : null;
          // The speaker, or the main character for her own thoughts.
          final figure = line == null ? null : _bundle.figureOf(line);
          final side = state.cast.sideOf(figure) ?? StageSide.left;

          // A background still downloading keeps the last one up.
          final source = _bundle.background(state.background);
          if (source != null || !_bundle.backgroundPending(state.background)) {
            _shownArt = source;
            _shownKey = state.background;
          }
          // Keyed by what is drawn, not by the scene's key, so two scenes
          // without uploaded art don't sweep the same stand-in over itself.
          final Object art = _shownArt ?? 'fallback';

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: stop is LineStop || stop is TitleStop ? _reader.next : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                LivingBackground(
                  tag: art,
                  ambience: Ambience.from(state.ambience),
                  scenery: _shownArt == null ? null : _bundle.living(_shownKey),
                  image: StoryArtImage(
                    key: ValueKey(art),
                    source: _shownArt,
                    fallback: StoryArtFallback(story: _bundle.story),
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, 0.22, 0.55, 1],
                        colors: [
                          Color(0x66000000),
                          Color(0x00000000),
                          Color(0x00000000),
                          Color(0x8C000000),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  width: size.width,
                  height: StoryStage.heightFor(size),
                  // The main character on the left, whoever she talks with
                  // on the right; they stay through narration and choices,
                  // and step out for a title card or the chapter's end.
                  child: StoryStage(
                    cast: state.cast,
                    visible: stop is LineStop || stop is ChoiceStop,
                    look: outfit,
                    artOf: (who, expression) =>
                        _bundle.sprite(who, expression: expression, outfit: outfit),
                    fallbackOf: (who) => _bundle.spritePending(who, outfit: outfit)
                        ? const SizedBox.shrink()
                        : _SpeakerMark(name: _bundle.script.speakerName(who)),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 650),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: stop is TitleStop
                      ? _TitleCard(
                          key: ValueKey(state.beatKey),
                          title: stop.title,
                          label: stop.label,
                          // Only if the reader hasn't tapped on already: the
                          // card is still fading out then.
                          onDone: () {
                            if (_reader.state.stop == stop) _reader.next();
                          },
                        )
                      : const SizedBox.shrink(),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _ReaderTopBar(
                        chapterLabel: 'Chapter ${_bundle.script.number}',
                        title: _bundle.script.title,
                        onBack: state.canGoBack ? _reader.back : null,
                        onWardrobe: story.wardrobe == null
                            ? null
                            : () => OutfitPickerPage.open(context, story),
                      ),
                      _Toast(text: state.toast, id: state.toastId),
                      const Spacer(),
                      Padding(
                        padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
                        child: AnimatedSwitcher(
                          // The old card fades out before the new one fades
                          // in, so texts of different lengths never overlap.
                          duration: const Duration(milliseconds: 440),
                          switchInCurve: const Interval(0.45, 1),
                          switchOutCurve: const Interval(0.45, 1),
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.bottomCenter,
                            children: [...previous, ?current],
                          ),
                          child: _beat(context, state, side),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _beat(BuildContext context, ReaderState state, StageSide side) {
    final key = ValueKey(state.beatKey);
    return switch (state.stop) {
      LineStop(:final step) => StoryDialogueBox(
        key: key,
        text: step.text,
        kind: step.kind,
        speakerName: step.speaker == null ? null : _bundle.script.speakerName(step.speaker!),
        source: step.source,
        side: side,
        isUsable: _reader.isAvailable,
        onChoose: _choose,
      ),
      TitleStop() => SizedBox.shrink(key: key),
      ChoiceStop(:final step) => StoryDialogueBox(
        key: key,
        text: step.prompt,
        choices: step.options,
        isUsable: _reader.isAvailable,
        onChoose: _choose,
      ),
      final ChapterEndStop stop => StoryDialogueBox(
        key: key,
        text: '',
        isUsable: _reader.isAvailable,
        onChoose: _choose,
        ending: _ChapterEnd(
          title: stop.title,
          hasNextChapter: _bundle.hasNextChapter,
          busy: _busy,
          onContinue: () => _continue(stop),
          onReplay: _replay,
          onFinish: () => _finish(stop),
        ),
      ),
    };
  }
}

/// The opening of a new part of the chapter: the scene's art dims, and its
/// label and title rise into the middle between two gold rules. It moves on
/// by itself after a moment, or at a tap.
class _TitleCard extends StatefulWidget {
  final String title;
  final String? label;
  final VoidCallback onDone;

  const _TitleCard({super.key, required this.title, required this.label, required this.onDone});

  @override
  State<_TitleCard> createState() => _TitleCardState();
}

class _TitleCardState extends State<_TitleCard> {
  static const _shown = Duration(milliseconds: 2800);
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_shown, widget.onDone);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = StoryFramePalette.of(context.colors).gold;
    final label = widget.label;

    Widget rule() => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [gold.withValues(alpha: 0), gold.withValues(alpha: 0.8), gold.withValues(alpha: 0)],
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0x99000000)),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label != null) ...[
                  Text(
                    label.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: context.text.label.copyWith(color: gold),
                  ),
                  SizedBox(height: 14.h),
                ],
                Row(
                  children: [
                    rule(),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      child: EightPointStar(size: 14.r, strokeWidth: 1, color: gold),
                    ),
                    rule(),
                  ],
                ),
                SizedBox(height: 16.h),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: context.text.display.copyWith(color: _white, fontSize: 38.sp),
                ),
                SizedBox(height: 16.h),
                Row(children: [rule()]),
                SizedBox(height: 28.h),
                StoryContinueMark(color: gold),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeakerMark extends StatelessWidget {
  final String name;

  const _SpeakerMark({required this.name});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, -0.3),
      child: EightPointStar(
        size: 170.r,
        strokeWidth: 1.5,
        color: _white.withValues(alpha: 0.4),
        child: Text(
          name.isEmpty ? '' : name.characters.first.toUpperCase(),
          style: context.text.display.copyWith(fontSize: 56.sp, color: _white),
        ),
      ),
    );
  }
}

class _ReaderTopBar extends StatelessWidget {
  final String chapterLabel;
  final String title;
  final VoidCallback? onBack;

  /// Opens the main character's wardrobe; null hides the hanger.
  final VoidCallback? onWardrobe;

  const _ReaderTopBar({
    required this.chapterLabel,
    required this.title,
    required this.onBack,
    this.onWardrobe,
  });

  @override
  Widget build(BuildContext context) {
    final onWardrobe = this.onWardrobe;
    // Room for the hanger on the left too, so the title stays centred.
    final balance = SizedBox(width: 48.r);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: Row(
        children: [
          _RoundIconButton(
            icon: CupertinoIcons.xmark,
            onPressed: () => Navigator.of(context).pop(),
          ),
          if (onWardrobe != null) balance,
          Expanded(
            child: Column(
              children: [
                Text(
                  chapterLabel.toUpperCase(),
                  style: context.text.label.copyWith(color: _white.withValues(alpha: 0.75)),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.body.copyWith(color: _white, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (onWardrobe != null) ...[
            _RoundIconButton(
              glyph: HangerIcon(size: 20.r, color: _white),
              onPressed: onWardrobe,
            ),
            SizedBox(width: 8.r),
          ],
          _RoundIconButton(icon: CupertinoIcons.arrow_uturn_left, onPressed: onBack),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData? icon;

  /// Drawn in place of [icon].
  final Widget? glyph;
  final VoidCallback? onPressed;

  const _RoundIconButton({this.icon, this.glyph, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: const BoxDecoration(color: Color(0x47000000), shape: BoxShape.circle),
        alignment: Alignment.center,
        child:
            glyph ??
            Icon(
              icon,
              size: 18.r,
              color: _white.withValues(alpha: onPressed == null ? 0.35 : 1),
            ),
      ),
    );
  }
}

/// A small pill under the top bar that flashes what a choice changed
/// ("Belief +4") or a story note, then fades away.
class _Toast extends StatefulWidget {
  final String? text;
  final int id;

  const _Toast({required this.text, required this.id});

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  bool _visible = false;
  String _text = '';

  @override
  void didUpdateWidget(_Toast oldWidget) {
    super.didUpdateWidget(oldWidget);
    final text = widget.text;
    if (text == null || widget.id == oldWidget.id) return;
    setState(() {
      _text = text;
      _visible = true;
    });
    final id = widget.id;
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted && widget.id == id) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 300),
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, -0.3),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        child: Container(
          margin: EdgeInsets.only(top: 6.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.sparkles, size: 14.r, color: colors.accent),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  _text,
                  textAlign: TextAlign.center,
                  style: context.text.caption.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The end of a chapter: go on to the next one, read it again, or stop here
/// (the run is saved and the story's downloads leave the phone).
class _ChapterEnd extends StatelessWidget {
  final String title;
  final bool hasNextChapter;
  final bool busy;
  final VoidCallback onContinue;
  final VoidCallback onReplay;
  final VoidCallback onFinish;

  const _ChapterEnd({
    required this.title,
    required this.hasNextChapter,
    required this.busy,
    required this.onContinue,
    required this.onReplay,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hasNextChapter ? 'CHAPTER COMPLETE' : 'THE END',
          textAlign: TextAlign.center,
          style: context.text.label.copyWith(color: context.colors.accent),
        ),
        if (title.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text(title, textAlign: TextAlign.center, style: context.text.title),
        ],
        SizedBox(height: 16.h),
        StoryChoiceBanner(
          label: hasNextChapter ? 'Next chapter' : 'Finish story',
          primary: true,
          busy: busy,
          enabled: true,
          onPressed: hasNextChapter ? onContinue : onFinish,
        ),
        SizedBox(height: 10.h),
        StoryChoiceBanner(label: 'Replay chapter', enabled: !busy, onPressed: onReplay),
        if (hasNextChapter) ...[
          SizedBox(height: 4.h),
          CupertinoButton(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            minimumSize: Size.zero,
            onPressed: busy ? null : onFinish,
            child: Text(
              'Stop here for now',
              style: context.text.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}
