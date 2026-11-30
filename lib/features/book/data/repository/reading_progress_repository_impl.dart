import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/book/domain/entity/reading_progress.dart';
import 'package:islamic_app/features/book/domain/repository/reading_progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

@LazySingleton(as: ReadingProgressRepository)
class ReadingProgressRepositoryImpl implements ReadingProgressRepository {
  static const _furthestKey = 'quran_reading_progress';
  static const _leftOffKey = 'quran_reading_left_off';
  static const _lastSurahKey = 'quran_last_surah';

  final SharedPreferences _prefs;

  ReadingProgressRepositoryImpl(this._prefs);

  @override
  ReadingProgress load() => ReadingProgress(
    furthest: _readMap(_furthestKey, (value) => (value as num).toDouble()),
    leftOff: _readMap(_leftOffKey, (value) => (value as num).toInt()),
    lastSurah: _prefs.getInt(_lastSurahKey),
  );

  @override
  Future<void> save(ReadingProgress progress) async {
    await (
      _prefs.setString(_furthestKey, _encode(progress.furthest)),
      _prefs.setString(_leftOffKey, _encode(progress.leftOff)),
      progress.lastSurah == null
          ? _prefs.remove(_lastSurahKey)
          : _prefs.setInt(_lastSurahKey, progress.lastSurah!),
    ).wait;
  }

  Map<int, T> _readMap<T>(String key, T Function(Object? value) parse) {
    final raw = _prefs.getString(key);
    if (raw == null) return const {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries)
          ?int.tryParse(key): parse(value),
      };
    } catch (_) {
      return const {}; // Unreadable: start fresh rather than crash.
    }
  }

  static String _encode(Map<int, num> map) =>
      jsonEncode(map.map((surah, value) => MapEntry('$surah', value)));
}
