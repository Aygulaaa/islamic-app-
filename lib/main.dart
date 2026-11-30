import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/navigation/app_router.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/theme/theme_cubit.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_state.dart';
import 'package:islamic_app/features/book/presentation/providers/reading_progress_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart';
import 'package:islamic_app/features/qada/presentation/providers/qada_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/chapter_session_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/stories_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart';
import 'core/di/injection_container.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  await dotenv.load(fileName: ".env");

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );

  await configureDependencies();

  runApp(const MyApp());
}

/// Text follows the smaller of the width/height scales (like `.r`), capped so
/// tablets and landscape phones don't get oversized text and small phones
/// stay readable.
double _fontSize(num size, ScreenUtil screen) =>
    size.toDouble() *
    math.min(screen.scaleWidth, screen.scaleHeight).clamp(0.85, 1.3);

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthCubit _authCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authCubit = sl<AuthCubit>();
    _router = AppRouter.router(_authCubit);
    _authCubit.checkCurrentUser();
    sl<StoriesCubit>().load();
    sl<PrayerTimesCubit>().start();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authCubit),
        BlocProvider.value(value: sl<ThemeCubit>()),
        BlocProvider.value(value: sl<StoriesCubit>()),
        BlocProvider.value(value: sl<StoryProgressCubit>()),
        BlocProvider.value(value: sl<ChapterSessionCubit>()),
        BlocProvider.value(value: sl<WardrobeCubit>()),
        BlocProvider.value(value: sl<ReadingProgressCubit>()),
        BlocProvider.value(value: sl<QadaCubit>()),
        BlocProvider.value(value: sl<PrayerTimesCubit>()),
      ],
      // The qada count belongs to an account: reload it when that changes.
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            current is AuthAuthenticated || current is AuthUnauthenticated,
        listener: (_, _) => sl<QadaCubit>().reload(),
        // Sizes in the code are for a 390 x 844 screen (iPhone 12-16) and are
        // scaled with .w / .h / .r / .sp to the real screen.
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          splitScreenMode: true,
          fontSizeResolver: _fontSize,
          builder: (context, _) => BlocBuilder<ThemeCubit, bool>(
            builder: (context, isNight) {
              final theme = isNight
                  ? AppThemeData.dark()
                  : AppThemeData.light();

              return AppTheme(
                data: theme,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: isNight
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark,
                  child: CupertinoApp.router(
                    debugShowCheckedModeBanner: false,
                    theme: theme.cupertino,
                    routerConfig: _router,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
