import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/features/stories/domain/engine/story_engine.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_bundle.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_script.dart';
import 'package:islamic_app/features/stories/domain/entities/stage_cast.dart';

/// What the reader shows right now.
class ReaderState {
  final StoryStop stop;
  final String sceneId;
  final int step;

  /// Story variables at this beat (for the bookmark).
  final Map<String, dynamic> values;
  final String? background;
  final String? ambience;
  final bool canGoBack;

  /// Who stands on the stage, on which side, and who is talking.
  final StageCast cast;

  /// Short note to flash ("Belief +4"), with an id so the same text twice
  /// still shows twice.
  final String? toast;
  final int toastId;

  const ReaderState({
    required this.stop,
    required this.sceneId,
    required this.step,
    required this.values,
    required this.background,
    required this.ambience,
    required this.canGoBack,
    this.cast = StageCast.empty,
    this.toast,
    this.toastId = 0,
  });

  /// Identifies the beat, for animating from one to the next.
  String get beatKey => '$sceneId:$step:${stop.runtimeType}';
}

/// Plays one chapter with the [StoryEngine]: taps, choices, going back to the
/// last choice and replaying. Saving bookmarks and runs is left to the page,
/// so this stays plain logic.
class StoryReaderCubit extends Cubit<ReaderState> {
  final ChapterBundle bundle;
  final StoryEngine _engine;

  /// The story variables the chapter began with (carried over from earlier
  /// chapters), for replaying it.
  final Map<String, dynamic> _startValues;

  /// The places the reader made a choice, for going back to it.
  final _history = <StorySnapshot>[];
  int _toastId = 0;

  StoryReaderCubit._(this.bundle, this._engine, this._startValues)
    : super(_describe(bundle, _engine, _engine.next(), canGoBack: false));

  /// Opens the chapter at [sceneId] / [step] when the bookmark points into
  /// it, else at its start; [values] carry over from earlier chapters, and
  /// [startValues] are what a replay starts from (default: [values] when the
  /// chapter opens at its start).
  factory StoryReaderCubit(
    ChapterBundle bundle, {
    String? sceneId,
    int step = 0,
    Map<String, dynamic>? values,
    Map<String, dynamic>? startValues,
  }) {
    final script = bundle.script;
    final resume = sceneId != null && script.scenes.containsKey(sceneId);
    return StoryReaderCubit._(
      bundle,
      StoryEngine(
        StoryState(
          script: script,
          sceneId: resume ? sceneId : script.startSceneId,
          stepIndex: resume ? step : 0,
          values: values,
        ),
      ),
      {...?startValues ?? (resume ? null : values)},
    );
  }

  ChapterScript get script => bundle.script;

  bool isAvailable(StoryChoice choice) => _engine.isAvailable(choice);

  /// Tap on a line or a title card: show the next beat.
  void next() {
    switch (state.stop) {
      case final LineStop stop:
        _engine.pass(stop);
      case TitleStop():
        _engine.passTitle();
      default:
        return;
    }
    _drive();
  }

  void choose(StoryChoice choice) {
    if (state.stop is! ChoiceStop) return;
    final before = _engine.state.snapshot();
    if (!_engine.choose(choice)) return;
    _history.add(before);
    _drive();
  }

  /// Back to the last choice, with the variables as they were then.
  void back() {
    if (_history.isEmpty) return;
    _engine.state.restore(_history.removeLast());
    _engine.state.takeNotes();
    _drive(fresh: true);
  }

  /// The chapter from its start, with the variables it began with.
  void replay() {
    _history.clear();
    _engine.state.restore(
      StorySnapshot(script.startSceneId, 0, {...script.variables, ..._startValues}),
    );
    _engine.state.takeNotes();
    _drive(fresh: true);
  }

  /// Shows the next beat; [fresh] after a jump (back, replay), where the
  /// stage starts empty.
  void _drive({bool fresh = false}) {
    final stop = _engine.next();
    final notes = _engine.state.takeNotes();
    emit(
      _describe(
        bundle,
        _engine,
        stop,
        canGoBack: _history.isNotEmpty,
        toast: notes.isEmpty ? null : notes.join('\n'),
        toastId: notes.isEmpty ? _toastId : ++_toastId,
        previous: state,
        fresh: fresh,
      ),
    );
  }

  static ReaderState _describe(
    ChapterBundle bundle,
    StoryEngine engine,
    StoryStop stop, {
    required bool canGoBack,
    String? toast,
    int toastId = 0,
    ReaderState? previous,
    bool fresh = false,
  }) {
    final script = engine.script;
    final scene = engine.scene;
    final line = stop is LineStop ? stop.step : null;
    // Past the chapter's last scene the art of the last beat stays up; so
    // does a line's own art through a choice or title in the same scene,
    // instead of flicking back to the scene's art for one beat.
    final sameScene = !fresh && previous != null && previous.sceneId == engine.state.sceneId;
    final background = scene == null || (line == null && sameScene)
        ? previous?.background ?? script.background
        : script.backgroundOf(scene, line);
    return ReaderState(
      stop: stop,
      sceneId: engine.state.sceneId,
      step: engine.state.stepIndex,
      values: {...engine.state.values},
      background: background,
      ambience: scene == null
          ? previous?.ambience ?? script.ambience
          : script.ambienceOf(scene, line),
      canGoBack: canGoBack,
      cast: _cast(
        bundle,
        stop,
        // A new place, a title card, the end or a jump clears the stage; a
        // choice doesn't, so the talk goes on after it.
        fresh ||
                previous == null ||
                previous.background != background ||
                stop is TitleStop ||
                stop is ChapterEndStop
            ? StageCast.empty
            : previous.cast,
      ),
      toast: toast,
      toastId: toastId,
    );
  }

  static StageCast _cast(ChapterBundle bundle, StoryStop stop, StageCast before) {
    if (stop is! LineStop) return before.hush();
    final figure = bundle.figureOf(stop.step);
    if (figure == null || !bundle.showsSprite(figure)) return before.hush();
    return before.speak(figure, expression: stop.step.expression, protagonist: bundle.protagonist);
  }
}
