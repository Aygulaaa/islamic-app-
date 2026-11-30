import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// How the app reaches the Backblaze B2 bucket that holds story art.
class B2Config {
  /// Download root of a public bucket (or a CDN in front of it), e.g.
  /// `https://f005.backblazeb2.com/file/AppAssets1234`.
  final String downloadBaseUrl;

  /// Supabase Edge Function that hands out download tokens for a private
  /// bucket; empty for a public bucket.
  final String tokenFunction;

  const B2Config({required this.downloadBaseUrl, this.tokenFunction = ''});

  bool get isConfigured => downloadBaseUrl.isNotEmpty || tokenFunction.isNotEmpty;
}

/// A short-lived token that lets the app download from a private bucket
/// (B2's `b2_get_download_authorization`), issued by the Edge Function so
/// the B2 application key never ships inside the app.
class B2DownloadToken {
  final String downloadUrl;
  final String bucketName;
  final String value;
  final DateTime expiresAt;

  const B2DownloadToken({
    required this.downloadUrl,
    required this.bucketName,
    required this.value,
    required this.expiresAt,
  });

  bool get isFresh =>
      DateTime.now().isBefore(expiresAt.subtract(const Duration(minutes: 5)));
}

/// Turns a bucket path (`stories/x/backgrounds/hall.webp`) into a download
/// URL: `<downloadBaseUrl>/<path>` for a public bucket, or
/// `<downloadUrl>/file/<bucket>/<path>?Authorization=<token>` for a private
/// one. Each path segment is URL-encoded, so folder names with spaces
/// (`main character/`) work as they are.
///
/// A path asked for again gets the same future back while its token is
/// fresh, so a widget that rebuilds doesn't flash its placeholder. A path
/// that got no URL is not remembered: the next call tries again.
class B2UrlBuilder {
  /// After the Edge Function fails, wait this long before asking again, so a
  /// screen full of covers doesn't send one request each.
  static const _retryAfter = Duration(seconds: 30);

  final B2Config _config;
  final SupabaseClient _client;
  B2DownloadToken? _token;
  Future<B2DownloadToken?>? _pending;
  DateTime? _failedAt;
  final _resolved = <String, Future<Uri?>>{};

  B2UrlBuilder(this._config, this._client);

  bool get isConfigured => _config.isConfigured;

  Future<Uri?> url(String remotePath) {
    if (_token case final token? when !token.isFresh) {
      // URLs carrying the old token would be refused: build them again.
      _token = null;
      _resolved.clear();
    }
    return _resolved[remotePath] ??= _remembered(remotePath);
  }

  Future<Uri?> _remembered(String remotePath) async {
    final url = await _build(remotePath);
    if (url == null) _resolved.remove(remotePath);
    return url;
  }

  Future<Uri?> _build(String remotePath) async {
    if (remotePath.startsWith('http://') || remotePath.startsWith('https://')) {
      return Uri.parse(remotePath);
    }
    final path = encodePath(remotePath);

    if (_config.tokenFunction.isNotEmpty) {
      final token = await _freshToken();
      if (token != null) {
        return Uri.parse(
          '${_trim(token.downloadUrl)}/file/${Uri.encodeComponent(token.bucketName)}'
          '/$path?Authorization=${Uri.encodeQueryComponent(token.value)}',
        );
      }
    }
    if (_config.downloadBaseUrl.isEmpty) return null;
    return Uri.parse('${_trim(_config.downloadBaseUrl)}/$path');
  }

  static String encodePath(String path) => path
      .split('/')
      .where((segment) => segment.isNotEmpty)
      .map(Uri.encodeComponent)
      .join('/');

  static String _trim(String url) => url.replaceAll(RegExp(r'/+$'), '');

  /// One token request at a time; reused until five minutes before expiry.
  Future<B2DownloadToken?> _freshToken() {
    final token = _token;
    if (token != null && token.isFresh) return Future.value(token);
    final failedAt = _failedAt;
    if (failedAt != null && DateTime.now().difference(failedAt) < _retryAfter) {
      return Future.value(null);
    }
    return _pending ??= _requestToken().whenComplete(() => _pending = null);
  }

  Future<B2DownloadToken?> _requestToken() async {
    try {
      final data = await fetchToken();
      if (data is! Map) throw FormatException('Unexpected answer: $data');
      final seconds = (data['expiresIn'] as num?)?.toInt() ?? 3600;
      _failedAt = null;
      return _token = B2DownloadToken(
        downloadUrl: data['downloadUrl'] as String,
        bucketName: data['bucketName'] as String,
        value: data['token'] as String,
        expiresAt: DateTime.now().add(Duration(seconds: seconds)),
      );
    } catch (e) {
      _failedAt = DateTime.now();
      debugPrint('B2 download token unavailable: $e');
      return null;
    }
  }

  /// The Edge Function's answer: `{ downloadUrl, bucketName, token, expiresIn }`.
  @visibleForTesting
  Future<Object?> fetchToken() async =>
      (await _client.functions.invoke(_config.tokenFunction, method: HttpMethod.get)).data;
}
