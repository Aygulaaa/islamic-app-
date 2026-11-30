import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Story art saved on the phone, one file per bucket path, grouped by story:
///
/// ```
/// <documents>/story_assets/<story id>/<bucket path, "/" → "__">
/// ```
///
/// A manifest in SharedPreferences remembers which bucket path each file
/// holds, so a story's files can be found, kept or deleted as a set.
@lazySingleton
class StoryFileStore {
  static const _manifestKey = 'story_assets_manifest_v2';
  static const _rootFolder = 'story_assets';

  final Dio _dio;
  final SharedPreferences _prefs;

  /// storyId → (bucket path → file name), loaded once.
  Map<String, Map<String, String>>? _manifest;

  StoryFileStore(@Named('storyDownload') this._dio, this._prefs);

  /// The saved file for [remotePath], or null when it isn't on the phone.
  Future<File?> file(String storyId, String remotePath) async {
    final name = _entries()[storyId]?[remotePath];
    if (name == null) return null;
    final file = File('${(await _storyDir(storyId)).path}/$name');
    if (file.existsSync()) return file;
    _forget(storyId, {remotePath});
    return null;
  }

  /// Tries per file: a dropped connection is common with several large
  /// downloads at once, and a missing picture stays missing all chapter.
  static const _attempts = 4;

  /// Downloads [url] as the file for [remotePath]. The download lands in a
  /// `.part` file first, so a cancelled or failed one never leaves a broken
  /// image behind. A dropped connection or a server error is tried again.
  /// Returns null on failure.
  Future<File?> download(String storyId, String remotePath, Uri url) async {
    final dir = await _storyDir(storyId);
    final name = remotePath.replaceAll('/', '__');
    final target = File('${dir.path}/$name');
    final partial = File('${target.path}.part');

    for (var attempt = 1; attempt <= _attempts; attempt++) {
      try {
        final response = await _dio.downloadUri(url, partial.path);
        // An error page served with 200 is not an image.
        final type = response.headers.value(Headers.contentTypeHeader) ?? '';
        if (type.contains('json') || type.contains('html') || type.contains('xml')) {
          throw FileSystemException('Not an image ($type)', url.toString());
        }
        await partial.rename(target.path);
        (_entries()[storyId] ??= {})[remotePath] = name;
        await _save();
        return target;
      } on DioException catch (e) {
        if (attempt < _attempts && _isTransient(e)) {
          debugPrint('Story asset "$remotePath" download dropped (${e.type.name}), trying again');
          _deleteQuietly(partial);
          await Future.delayed(Duration(milliseconds: 600 * attempt));
          continue;
        }
        debugPrint('Story asset "$remotePath" failed to download: ${e.message}');
      } on FileSystemException catch (e) {
        debugPrint('Story asset "$remotePath" failed to save: ${e.message}');
      }
      break;
    }
    _deleteQuietly(partial);
    return null;
  }

  /// Worth another try: the connection broke or the server stumbled, as
  /// opposed to a file that isn't there (404) or isn't allowed (401/403).
  static bool _isTransient(DioException e) => switch (e.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.unknown => true,
    DioExceptionType.badResponse => (e.response?.statusCode ?? 0) >= 500 || e.response?.statusCode == 429,
    _ => false,
  };

  /// Deletes [storyId]'s files whose bucket path is not in [keep].
  Future<void> retainOnly(String storyId, Set<String> keep) async {
    final files = _entries()[storyId];
    if (files == null) return;
    final drop = files.keys.where((path) => !keep.contains(path)).toSet();
    if (drop.isEmpty) return;

    final dir = await _storyDir(storyId);
    for (final path in drop) {
      _deleteQuietly(File('${dir.path}/${files[path]}'));
    }
    _forget(storyId, drop);
  }

  /// Deletes every file [storyId] downloaded.
  Future<void> purge(String storyId) async {
    _entries().remove(storyId);
    await _save();
    final dir = Directory('${(await _root()).path}/$storyId');
    try {
      if (dir.existsSync()) await dir.delete(recursive: true);
    } on FileSystemException catch (e) {
      // Forgotten by the manifest either way; the next purge finishes it.
      debugPrint('Story assets of "$storyId" failed to purge: ${e.message}');
    }
  }

  Map<String, Map<String, String>> _entries() {
    final cached = _manifest;
    if (cached != null) return cached;
    try {
      final raw = _prefs.getString(_manifestKey);
      if (raw == null) return _manifest = {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return _manifest = {
        for (final MapEntry(key: storyId, value: files) in decoded.entries)
          storyId: (files as Map).map((path, name) => MapEntry('$path', '$name')),
      };
    } catch (_) {
      return _manifest = {}; // Unreadable manifest: download again.
    }
  }

  void _forget(String storyId, Set<String> paths) {
    _entries()[storyId]?.removeWhere((path, _) => paths.contains(path));
    _save();
  }

  Future<void> _save() => _prefs.setString(_manifestKey, jsonEncode(_entries()));

  Future<Directory> _root() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/$_rootFolder');
  }

  Future<Directory> _storyDir(String storyId) async {
    final dir = Directory('${(await _root()).path}/$storyId');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Goes with the folder at the next purge.
    }
  }
}
