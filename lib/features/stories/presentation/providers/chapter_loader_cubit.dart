import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_bundle.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/usecases/prepare_chapter.dart';

class ChapterLoaderState extends Equatable {
  final ChapterStage stage;
  final double progress;
  final ChapterBundle? bundle;
  final String? error;

  const ChapterLoaderState({
    this.stage = ChapterStage.script,
    this.progress = 0,
    this.bundle,
    this.error,
  });

  @override
  List<Object?> get props => [stage, progress, bundle, error];
}

/// Drives the chapter loading screen: script first, then the opening art.
@injectable
class ChapterLoaderCubit extends Cubit<ChapterLoaderState> {
  final PrepareChapter _prepare;
  StreamSubscription<ChapterPreparation>? _subscription;
  Story? _story;
  int _index = 0;
  String? _fromScene;
  String? _outfit;

  ChapterLoaderCubit(this._prepare) : super(const ChapterLoaderState());

  /// Prepares chapter [index] to open at [fromScene], with the main
  /// character in [outfit].
  void start(Story story, int index, {String? fromScene, String? outfit}) {
    _story = story;
    _index = index;
    _fromScene = fromScene;
    _outfit = outfit;
    _subscription?.cancel();
    emit(const ChapterLoaderState());
    _subscription = _prepare(story, index, fromScene: fromScene, outfit: outfit).listen(
      (event) => emit(switch (event) {
        PreparingChapter(:final stage, :final progress) =>
          ChapterLoaderState(stage: stage, progress: progress),
        ChapterReady(:final bundle) =>
          ChapterLoaderState(stage: ChapterStage.art, progress: 1, bundle: bundle),
        ChapterFailed(:final message) =>
          ChapterLoaderState(stage: state.stage, progress: state.progress, error: message),
      }),
      onError: (Object e) => emit(
        ChapterLoaderState(
          stage: state.stage,
          progress: state.progress,
          error: 'Something went wrong while opening the chapter.',
        ),
      ),
    );
  }

  void retry() {
    final story = _story;
    if (story != null) start(story, _index, fromScene: _fromScene, outfit: _outfit);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
