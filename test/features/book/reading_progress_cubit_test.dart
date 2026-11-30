import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/book/data/repository/reading_progress_repository_impl.dart';
import 'package:islamic_app/features/book/domain/entity/surah_ayah_entity.dart';
import 'package:islamic_app/features/book/presentation/providers/reading_progress_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

Surah _surah(int number, int ayahs) => Surah(
  number: number,
  name: '',
  englishName: '$number',
  englishTranslation: '',
  numberOfAyahs: ayahs,
  revelationType: '',
);

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('keeps the furthest point read, and counts the very end', () {
    final cubit = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));

    cubit.record(2, 0.4);
    cubit.record(2, 0.2);
    expect(cubit.state.furthest[2], 0.4, reason: 'scrolling back keeps the furthest point');

    cubit.record(2, 0.405);
    expect(cubit.state.furthest[2], 0.4, reason: 'tiny steps are skipped');

    cubit.record(2, 1);
    expect(cubit.state.furthest[2], 1);
  });

  test('the whole-Quran share weighs each surah by its length', () {
    final cubit = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));
    cubit.record(1, 1);
    cubit.record(2, 0.5);

    expect(cubit.overall([_surah(1, 7), _surah(2, 286), _surah(3, 200)]), closeTo((7 + 143) / 493, 1e-9));
  });

  test('progress survives a restart', () {
    final first = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));
    first.record(36, 0.75);
    first.flush();

    final again = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));
    expect(again.state.furthest[36], 0.75);
  });

  test('remembers where the reader left off, scrolling either way', () {
    final cubit = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));

    cubit.leaveOff(2, 142);
    cubit.leaveOff(2, 40);
    expect(cubit.state.leftOff[2], 40, reason: 'scrolling back moves the bookmark too');
    expect(cubit.state.lastSurah, 2);

    cubit.leaveOff(18, 10);
    expect(cubit.state.lastSurah, 18);
    expect(cubit.state.leftOff[2], 40, reason: 'other surahs keep their place');
  });

  test('where the reader left off survives a restart', () {
    final first = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));
    first.record(36, 0.5);
    first.leaveOff(36, 41);
    first.flush();

    final again = ReadingProgressCubit(ReadingProgressRepositoryImpl(prefs));
    expect(again.state.leftOff[36], 41);
    expect(again.state.lastSurah, 36);
    expect(again.state.furthest[36], 0.5);
  });
}
