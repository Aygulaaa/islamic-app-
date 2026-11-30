/// The outfit the reader chose for each story's main character, kept on the
/// device.
abstract class StoryWardrobeRepository {
  /// Story id → outfit id.
  Map<String, String> chosenOutfits();

  Future<void> saveChosenOutfits(Map<String, String> outfits);
}
