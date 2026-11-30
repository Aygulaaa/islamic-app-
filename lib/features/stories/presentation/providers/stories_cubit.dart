import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/usecases/get_stories.dart';

enum StoriesStatus { loading, loaded, error }

class StoriesState extends Equatable {
  final StoriesStatus status;
  final List<Story> stories;

  const StoriesState({required this.status, this.stories = const []});

  @override
  List<Object?> get props => [status, stories];
}

/// The story library shared by the Home and Stories tabs: the saved copy
/// shows straight away, then [load] refreshes it.
@lazySingleton
class StoriesCubit extends Cubit<StoriesState> {
  final GetStories _getStories;

  StoriesCubit(this._getStories)
    : super(const StoriesState(status: StoriesStatus.loading)) {
    _loadCached();
  }

  Future<void> _loadCached() async {
    final cached = await _getStories.cached();
    if (cached.isNotEmpty && state.status == StoriesStatus.loading) {
      emit(StoriesState(status: StoriesStatus.loaded, stories: cached));
    }
  }

  Future<void> load() async {
    if (state.stories.isEmpty) {
      emit(const StoriesState(status: StoriesStatus.loading));
    }
    try {
      final stories = await _getStories();
      emit(StoriesState(status: StoriesStatus.loaded, stories: stories));
    } catch (_) {
      // Offline: keep showing the saved copy when there is one.
      if (state.stories.isEmpty) {
        final cached = await _getStories.cached();
        emit(
          cached.isEmpty
              ? const StoriesState(status: StoriesStatus.error)
              : StoriesState(status: StoriesStatus.loaded, stories: cached),
        );
      }
    }
  }
}
