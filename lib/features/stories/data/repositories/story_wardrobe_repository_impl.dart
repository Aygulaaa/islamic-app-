import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_wardrobe_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One JSON object (story id → outfit id) in SharedPreferences.
@LazySingleton(as: StoryWardrobeRepository)
class StoryWardrobeRepositoryImpl implements StoryWardrobeRepository {
  static const _key = 'story_outfits';

  final SharedPreferences _prefs;

  StoryWardrobeRepositoryImpl(this._prefs);

  @override
  Map<String, String> chosenOutfits() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (story, outfit) => MapEntry(story, outfit as String),
      );
    } catch (_) {
      return const {}; // Unreadable: the reader picks again.
    }
  }

  @override
  Future<void> saveChosenOutfits(Map<String, String> outfits) =>
      _prefs.setString(_key, jsonEncode(outfits));
}
