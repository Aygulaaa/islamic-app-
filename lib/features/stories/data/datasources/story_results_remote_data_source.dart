import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Writes finished chapter runs to Supabase.
abstract class StoryResultsRemoteDataSource {
  /// Saves one finished run; returns true when Supabase accepted it.
  Future<bool> save(ChapterResult result);
}

/// The `story_results` table (see
/// `supabase/migrations/20261113000000_create_story_results.sql`): one row per
/// ended chapter, with every choice of the session and the final variables.
@LazySingleton(as: StoryResultsRemoteDataSource)
class SupabaseStoryResultsDataSource implements StoryResultsRemoteDataSource {
  SupabaseStoryResultsDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> save(ChapterResult result) async {
    final user = _client.auth.currentUser;

    await _client.from('story_results').insert({
      if (user != null) 'user_id': user.id,
      'story_id': result.storyId,
      'chapter': result.chapter,
      'replayed': result.replayed,
      'choices': result.choices.map((choice) => choice.toJson()).toList(),
      'values': result.values,
      if (result.ending != null) 'ending': result.ending,
    });

    return true;
  }
}
