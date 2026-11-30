import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static String get bookApiBaseUrl =>
      dotenv.env['BOOK_API_BASE_URL'] ?? 'https://api.albook.cloud/v1';

  /// Download root of the Backblaze B2 bucket with the story art: the
  /// bucket's "Friendly URL" without the file name, e.g.
  /// `https://f005.backblazeb2.com/file/AppAssets1234`, or a CDN in front of
  /// it. See docs/STORY_ARCHITECTURE.md.
  static String get b2DownloadBaseUrl =>
      (dotenv.env['B2_DOWNLOAD_BASE_URL'] ?? '').trim().replaceAll(RegExp(r'/+$'), '');

  /// Supabase Edge Function that issues download tokens for a private
  /// bucket (`supabase/functions/b2-download-token`); leave empty for a
  /// public bucket.
  static String get b2TokenFunction => (dotenv.env['B2_TOKEN_FUNCTION'] ?? '').trim();
}
