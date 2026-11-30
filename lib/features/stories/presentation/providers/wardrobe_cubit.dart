import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/wardrobe.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_wardrobe_repository.dart';

/// The outfit chosen for each story's main character, keyed by story id.
/// The reader watches it, so a change shows on the very next beat.
@lazySingleton
class WardrobeCubit extends Cubit<Map<String, String>> {
  final StoryWardrobeRepository _repository;

  WardrobeCubit(this._repository) : super(_repository.chosenOutfits());

  /// True once the reader has picked an outfit for [story] (or it has none
  /// to pick), so the picker only opens unasked before the first chapter.
  bool hasChosen(Story story) => story.wardrobe == null || state.containsKey(story.id);

  /// What [story]'s main character wears now; null without a wardrobe.
  Outfit? outfitFor(Story story) => story.wardrobe?.outfit(state[story.id]);

  void choose(Story story, Outfit outfit) {
    final next = {...state, story.id: outfit.id};
    emit(next);
    _repository.saveChosenOutfits(next);
  }
}
