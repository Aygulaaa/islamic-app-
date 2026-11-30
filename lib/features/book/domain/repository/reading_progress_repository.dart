import 'package:islamic_app/features/book/domain/entity/reading_progress.dart';

/// How far the reader has got in each surah and where they left off, kept
/// on the device.
abstract class ReadingProgressRepository {
  ReadingProgress load();

  Future<void> save(ReadingProgress progress);
}
