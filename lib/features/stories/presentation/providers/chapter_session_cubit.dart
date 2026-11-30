import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/stories/domain/entities/chapter_result.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_progress_repository.dart';

/// The reading session of every story, keyed by story id: every choice made,
/// kept on the device until a chapter ends and the run goes to Supabase.
@lazySingleton
class ChapterSessionCubit extends Cubit<Map<String, ChapterSession>> {
  final StoryProgressRepository _repository;

  ChapterSessionCubit(this._repository) : super(_repository.sessions());

  ChapterSession _session(String storyId) =>
      state[storyId] ?? ChapterSession(storyId: storyId);

  void recordChoice(
    String storyId, {
    required int chapter,
    required String sceneId,
    required String label,
    required String next,
  }) {
    final session = _session(storyId);
    _put(
      session.copyWith(
        choices: [
          ...session.choices,
          ChapterChoiceRecord(
            chapter: chapter,
            sceneId: sceneId,
            label: label,
            next: next,
            at: DateTime.now(),
          ),
        ],
      ),
    );
  }

  /// [chapter] starts over: its choices leave the run, choices made in other
  /// chapters of the same session stay.
  void replay(String storyId, {required int chapter}) {
    final session = _session(storyId);
    _put(
      session.copyWith(
        replayed: true,
        choices: session.choices.where((c) => c.chapter != chapter).toList(),
      ),
    );
  }

  ChapterResult result(
    String storyId, {
    required int chapter,
    Map<String, dynamic> values = const {},
    String? ending,
  }) => _session(storyId).result(chapter: chapter, values: values, ending: ending);

  /// The run was saved to Supabase: nothing of it stays on the device.
  Future<void> clear(String storyId) async {
    emit({...state}..remove(storyId));
    await _repository.deleteSession(storyId);
  }

  void _put(ChapterSession session) {
    emit({...state, session.storyId: session});
    _repository.saveSession(session);
  }
}
