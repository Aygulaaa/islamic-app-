// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:islamic_app/core/di/app_module.dart' as _i793;
import 'package:islamic_app/core/theme/theme_cubit.dart' as _i985;
import 'package:islamic_app/features/auth/data/datasource/auth_remote_datasource.dart'
    as _i511;
import 'package:islamic_app/features/auth/data/repository/auth_repository_impl.dart'
    as _i559;
import 'package:islamic_app/features/auth/domain/repositories/auth_repository.dart'
    as _i1002;
import 'package:islamic_app/features/auth/domain/usecases/get_current_user.dart'
    as _i62;
import 'package:islamic_app/features/auth/domain/usecases/reset_password_usecase.dart'
    as _i89;
import 'package:islamic_app/features/auth/domain/usecases/sign_in_with_email_usecase.dart'
    as _i609;
import 'package:islamic_app/features/auth/domain/usecases/sign_in_with_google_usecase.dart'
    as _i550;
import 'package:islamic_app/features/auth/domain/usecases/sign_out_usecase.dart'
    as _i827;
import 'package:islamic_app/features/auth/domain/usecases/sign_up_with_email_usecase.dart'
    as _i185;
import 'package:islamic_app/features/auth/domain/usecases/verify_password.dart'
    as _i515;
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart'
    as _i24;
import 'package:islamic_app/features/book/data/datasource/book_remote_datasource.dart'
    as _i316;
import 'package:islamic_app/features/book/data/repository/book_repository_impl.dart'
    as _i935;
import 'package:islamic_app/features/book/data/repository/reading_progress_repository_impl.dart'
    as _i233;
import 'package:islamic_app/features/book/domain/repository/book_repository.dart'
    as _i1020;
import 'package:islamic_app/features/book/domain/repository/reading_progress_repository.dart'
    as _i150;
import 'package:islamic_app/features/book/domain/usecases/get_all_surahs.dart'
    as _i937;
import 'package:islamic_app/features/book/domain/usecases/get_available_translation.dart'
    as _i539;
import 'package:islamic_app/features/book/domain/usecases/get_surah_detail.dart'
    as _i585;
import 'package:islamic_app/features/book/domain/usecases/get_verse.dart'
    as _i458;
import 'package:islamic_app/features/book/presentation/providers/book_block.dart'
    as _i431;
import 'package:islamic_app/features/book/presentation/providers/home_cubit.dart'
    as _i881;
import 'package:islamic_app/features/book/presentation/providers/reading_progress_cubit.dart'
    as _i972;
import 'package:islamic_app/features/prayer_times/data/datasources/device_location_data_source.dart'
    as _i1000;
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_notification_scheduler.dart'
    as _i920;
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_time_calculator.dart'
    as _i645;
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_times_local_data_source.dart'
    as _i61;
import 'package:islamic_app/features/prayer_times/data/repositories/prayer_times_repository_impl.dart'
    as _i864;
import 'package:islamic_app/features/prayer_times/data/repositories/qibla_repository_impl.dart'
    as _i1001;
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart'
    as _i641;
import 'package:islamic_app/features/prayer_times/domain/repositories/qibla_repository.dart'
    as _i564;
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart'
    as _i682;
import 'package:islamic_app/features/prayer_times/presentation/providers/qibla_cubit.dart'
    as _i941;
import 'package:islamic_app/features/qada/data/datasources/qada_local_data_source.dart'
    as _i562;
import 'package:islamic_app/features/qada/data/datasources/qada_remote_data_source.dart'
    as _i282;
import 'package:islamic_app/features/qada/data/repositories/qada_repository_impl.dart'
    as _i852;
import 'package:islamic_app/features/qada/domain/repositories/qada_repository.dart'
    as _i311;
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart'
    as _i478;
import 'package:islamic_app/features/stories/data/datasources/backblaze/b2_url_builder.dart'
    as _i367;
import 'package:islamic_app/features/stories/data/datasources/story_file_store.dart'
    as _i273;
import 'package:islamic_app/features/stories/data/datasources/story_local_data_source.dart'
    as _i424;
import 'package:islamic_app/features/stories/data/datasources/story_remote_data_source.dart'
    as _i1025;
import 'package:islamic_app/features/stories/data/datasources/story_results_remote_data_source.dart'
    as _i578;
import 'package:islamic_app/features/stories/data/repositories/chapter_repository_impl.dart'
    as _i415;
import 'package:islamic_app/features/stories/data/repositories/story_asset_repository_impl.dart'
    as _i976;
import 'package:islamic_app/features/stories/data/repositories/story_catalog_repository_impl.dart'
    as _i170;
import 'package:islamic_app/features/stories/data/repositories/story_progress_repository_impl.dart'
    as _i933;
import 'package:islamic_app/features/stories/data/repositories/story_results_repository_impl.dart'
    as _i478;
import 'package:islamic_app/features/stories/data/repositories/story_wardrobe_repository_impl.dart'
    as _i462;
import 'package:islamic_app/features/stories/domain/repositories/chapter_repository.dart'
    as _i187;
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart'
    as _i843;
import 'package:islamic_app/features/stories/domain/repositories/story_catalog_repository.dart'
    as _i748;
import 'package:islamic_app/features/stories/domain/repositories/story_progress_repository.dart'
    as _i309;
import 'package:islamic_app/features/stories/domain/repositories/story_results_repository.dart'
    as _i1062;
import 'package:islamic_app/features/stories/domain/repositories/story_wardrobe_repository.dart'
    as _i514;
import 'package:islamic_app/features/stories/domain/usecases/get_stories.dart'
    as _i145;
import 'package:islamic_app/features/stories/domain/usecases/prepare_chapter.dart'
    as _i295;
import 'package:islamic_app/features/stories/domain/usecases/save_chapter_result.dart'
    as _i551;
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart'
    as _i87;
import 'package:islamic_app/features/stories/presentation/providers/chapter_loader_cubit.dart'
    as _i550;
import 'package:islamic_app/features/stories/presentation/providers/chapter_session_cubit.dart'
    as _i346;
import 'package:islamic_app/features/stories/presentation/providers/stories_cubit.dart'
    as _i281;
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart'
    as _i144;
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart'
    as _i558;
import 'package:shared_preferences/shared_preferences.dart' as _i460;
import 'package:supabase_flutter/supabase_flutter.dart' as _i454;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final appModule = _$AppModule();
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => appModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i454.SupabaseClient>(() => appModule.supabaseClient);
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i1000.DeviceLocationDataSource>(
      () => _i1000.DeviceLocationDataSource(),
    );
    gh.lazySingleton<_i920.PrayerNotificationScheduler>(
      () => _i920.PrayerNotificationScheduler(),
    );
    gh.lazySingleton<_i645.PrayerTimeCalculator>(
      () => _i645.PrayerTimeCalculator(),
    );
    gh.lazySingleton<_i424.StoryCacheDataSource>(
      () => _i424.StoryCacheDataSource(),
    );
    gh.lazySingleton<_i424.BundledStoryDataSource>(
      () => _i424.BundledStoryDataSource(),
    );
    gh.lazySingleton<_i511.AuthRemoteDataSource>(
      () => _i511.AuthRemoteDataSourceImpl(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i985.ThemeCubit>(
      () => _i985.ThemeCubit(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i61.PrayerTimesLocalDataSource>(
      () => _i61.PrayerTimesLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i562.QadaLocalDataSource>(
      () => _i562.QadaLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i564.QiblaRepository>(() => _i1001.QiblaRepositoryImpl());
    gh.lazySingleton<_i361.Dio>(
      () => appModule.storyDownloadDio,
      instanceName: 'storyDownload',
    );
    gh.lazySingleton<_i367.B2UrlBuilder>(
      () => appModule.b2UrlBuilder(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i150.ReadingProgressRepository>(
      () => _i233.ReadingProgressRepositoryImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i316.BookRemoteDataSource>(
      () => _i316.BookRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i309.StoryProgressRepository>(
      () => _i933.StoryProgressRepositoryImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i514.StoryWardrobeRepository>(
      () => _i462.StoryWardrobeRepositoryImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i1002.AuthRepository>(
      () => _i559.AuthRepositoryImpl(gh<_i511.AuthRemoteDataSource>()),
    );
    gh.lazySingleton<_i282.QadaRemoteDataSource>(
      () => _i282.QadaRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i1025.StoryRemoteDataSource>(
      () => _i1025.StoryRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i578.StoryResultsRemoteDataSource>(
      () => _i578.SupabaseStoryResultsDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i641.PrayerTimesRepository>(
      () => _i864.PrayerTimesRepositoryImpl(
        gh<_i61.PrayerTimesLocalDataSource>(),
        gh<_i1000.DeviceLocationDataSource>(),
        gh<_i645.PrayerTimeCalculator>(),
        gh<_i920.PrayerNotificationScheduler>(),
      ),
    );
    gh.lazySingleton<_i972.ReadingProgressCubit>(
      () => _i972.ReadingProgressCubit(gh<_i150.ReadingProgressRepository>()),
    );
    gh.lazySingleton<_i311.QadaRepository>(
      () => _i852.QadaRepositoryImpl(
        gh<_i562.QadaLocalDataSource>(),
        gh<_i282.QadaRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i346.ChapterSessionCubit>(
      () => _i346.ChapterSessionCubit(gh<_i309.StoryProgressRepository>()),
    );
    gh.lazySingleton<_i144.StoryProgressCubit>(
      () => _i144.StoryProgressCubit(gh<_i309.StoryProgressRepository>()),
    );
    gh.lazySingleton<_i478.QadaCubit>(
      () => _i478.QadaCubit(gh<_i311.QadaRepository>()),
    );
    gh.factory<_i941.QiblaCubit>(
      () => _i941.QiblaCubit(gh<_i564.QiblaRepository>()),
    );
    gh.lazySingleton<_i1062.StoryResultsRepository>(
      () => _i478.StoryResultsRepositoryImpl(
        gh<_i578.StoryResultsRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i273.StoryFileStore>(
      () => _i273.StoryFileStore(
        gh<_i361.Dio>(instanceName: 'storyDownload'),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i843.StoryAssetRepository>(
      () => _i976.StoryAssetRepositoryImpl(
        gh<_i273.StoryFileStore>(),
        gh<_i367.B2UrlBuilder>(),
      ),
    );
    gh.lazySingleton<_i187.ChapterRepository>(
      () => _i415.ChapterRepositoryImpl(
        gh<_i1025.StoryRemoteDataSource>(),
        gh<_i424.StoryCacheDataSource>(),
        gh<_i424.BundledStoryDataSource>(),
      ),
    );
    gh.lazySingleton<_i1020.BookRepository>(
      () => _i935.BookRepositoryImpl(gh<_i316.BookRemoteDataSource>()),
    );
    gh.lazySingleton<_i62.GetCurrentUserUseCase>(
      () => _i62.GetCurrentUserUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i89.ResetPasswordUseCase>(
      () => _i89.ResetPasswordUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i609.SignInWithEmailUseCase>(
      () => _i609.SignInWithEmailUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i550.SignInWithGoogleUseCase>(
      () => _i550.SignInWithGoogleUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i827.SignOutUseCase>(
      () => _i827.SignOutUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i185.SignUpWithEmailUseCase>(
      () => _i185.SignUpWithEmailUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i515.VerifyPasswordResetOtpUseCase>(
      () => _i515.VerifyPasswordResetOtpUseCase(gh<_i1002.AuthRepository>()),
    );
    gh.lazySingleton<_i748.StoryCatalogRepository>(
      () => _i170.StoryCatalogRepositoryImpl(
        gh<_i1025.StoryRemoteDataSource>(),
        gh<_i424.StoryCacheDataSource>(),
        gh<_i424.BundledStoryDataSource>(),
      ),
    );
    gh.lazySingleton<_i558.WardrobeCubit>(
      () => _i558.WardrobeCubit(gh<_i514.StoryWardrobeRepository>()),
    );
    gh.lazySingleton<_i682.PrayerTimesCubit>(
      () => _i682.PrayerTimesCubit(gh<_i641.PrayerTimesRepository>()),
    );
    gh.lazySingleton<_i145.GetStories>(
      () => _i145.GetStories(gh<_i748.StoryCatalogRepository>()),
    );
    gh.lazySingleton<_i281.StoriesCubit>(
      () => _i281.StoriesCubit(gh<_i145.GetStories>()),
    );
    gh.lazySingleton<_i295.PrepareChapter>(
      () => _i295.PrepareChapter(
        gh<_i187.ChapterRepository>(),
        gh<_i843.StoryAssetRepository>(),
      ),
    );
    gh.lazySingleton<_i937.GetAllSurahsUseCase>(
      () => _i937.GetAllSurahsUseCase(gh<_i1020.BookRepository>()),
    );
    gh.lazySingleton<_i539.GetAvailableTranslationsUseCase>(
      () => _i539.GetAvailableTranslationsUseCase(gh<_i1020.BookRepository>()),
    );
    gh.lazySingleton<_i585.GetSurahDetailUseCase>(
      () => _i585.GetSurahDetailUseCase(gh<_i1020.BookRepository>()),
    );
    gh.lazySingleton<_i458.GetVerseUseCase>(
      () => _i458.GetVerseUseCase(gh<_i1020.BookRepository>()),
    );
    gh.lazySingleton<_i551.SaveChapterResult>(
      () => _i551.SaveChapterResult(gh<_i1062.StoryResultsRepository>()),
    );
    gh.factory<_i24.AuthCubit>(
      () => _i24.AuthCubit(
        gh<_i62.GetCurrentUserUseCase>(),
        gh<_i609.SignInWithEmailUseCase>(),
        gh<_i185.SignUpWithEmailUseCase>(),
        gh<_i550.SignInWithGoogleUseCase>(),
        gh<_i827.SignOutUseCase>(),
        gh<_i89.ResetPasswordUseCase>(),
        gh<_i515.VerifyPasswordResetOtpUseCase>(),
      ),
    );
    gh.factory<_i550.ChapterLoaderCubit>(
      () => _i550.ChapterLoaderCubit(gh<_i295.PrepareChapter>()),
    );
    gh.lazySingleton<_i87.ResolveAssetUrl>(
      () => _i87.ResolveAssetUrl(gh<_i843.StoryAssetRepository>()),
    );
    gh.lazySingleton<_i87.ReleaseStoryAssets>(
      () => _i87.ReleaseStoryAssets(gh<_i843.StoryAssetRepository>()),
    );
    gh.lazySingleton<_i87.FetchOutfitArt>(
      () => _i87.FetchOutfitArt(gh<_i843.StoryAssetRepository>()),
    );
    gh.factory<_i881.HomeCubit>(
      () => _i881.HomeCubit(
        gh<_i937.GetAllSurahsUseCase>(),
        gh<_i458.GetVerseUseCase>(),
      ),
    );
    gh.factory<_i431.BookBloc>(
      () => _i431.BookBloc(
        gh<_i937.GetAllSurahsUseCase>(),
        gh<_i585.GetSurahDetailUseCase>(),
        gh<_i539.GetAvailableTranslationsUseCase>(),
      ),
    );
    return this;
  }
}

class _$AppModule extends _i793.AppModule {}

class _$RegisterModule extends _i793.RegisterModule {}
