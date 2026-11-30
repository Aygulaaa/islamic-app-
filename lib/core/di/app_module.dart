import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:islamic_app/core/config/env_config.dart';
import 'package:islamic_app/features/stories/data/datasources/backblaze/b2_url_builder.dart';

@module
abstract class AppModule {
  @lazySingleton
  SupabaseClient get supabaseClient => Supabase.instance.client;

  @preResolve
  Future<SharedPreferences> get prefs => SharedPreferences.getInstance();

  @Named('storyDownload')
  @lazySingleton
  Dio get storyDownloadDio => Dio(
    BaseOptions(
      // Story art can be slow to arrive on a weak connection; the loading
      // screen waits behind its spinner, so give it room.
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 2),
    ),
  );

  @lazySingleton
  B2UrlBuilder b2UrlBuilder(SupabaseClient client) => B2UrlBuilder(
    B2Config(
      downloadBaseUrl: EnvConfig.b2DownloadBaseUrl,
      tokenFunction: EnvConfig.b2TokenFunction,
    ),
    client,
  );
}

@module
abstract class RegisterModule {
  @lazySingleton
  Dio get dio {
    final dio = Dio(
      BaseOptions(
        // Free, keyless API whose response shape matches our models
        baseUrl: 'https://api.alquran.cloud/v1',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    // Optional: Add logging during development
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false,
        responseHeader: false,
        responseBody: false, // full surah payloads are too large to log
      ),
    );

    return dio;
  }
}
