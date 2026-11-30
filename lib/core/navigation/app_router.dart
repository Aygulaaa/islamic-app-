import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_app/core/navigation/main_shell_scaffold.dart';
import 'package:islamic_app/features/auth/presentation/screens/login_page.dart';
import 'package:islamic_app/features/book/presentation/pages/home_page.dart';
import 'package:islamic_app/features/book/presentation/pages/book_page.dart';
import 'package:islamic_app/features/profile/presentation/pages/profile_page.dart';
import 'package:islamic_app/features/stories/presentation/pages/stories_page.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_state.dart';

class AppRouter {
  static GoRouter router(AuthCubit authCubit) {
    return GoRouter(
      initialLocation: '/login',
      debugLogDiagnostics: true,
      refreshListenable: GoRouterRefreshStream(authCubit.stream),
      redirect: (BuildContext context, GoRouterState state) {
        final authState = authCubit.state;

        if (authState is AuthInitial || authState is AuthLoading) {
          return null;
        }

        final isAuthenticated = authState is AuthAuthenticated;
        final isLoggingIn = state.matchedLocation == '/login';

        // Unauthenticated users navigating outside of /login -> redirect to /login
        if (!isAuthenticated && !isLoggingIn) {
          return '/login';
        }

        // Authenticated users trying to access /login -> redirect to /home
        if (isAuthenticated && isLoggingIn) {
          return '/home';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (context, state) => const CupertinoLoginScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShellScaffold(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  name: 'home',
                  builder: (context, state) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/book',
                  name: 'book',
                  builder: (context, state) => const BookView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/stories',
                  name: 'stories',
                  builder: (context, state) => const StoriesPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  name: 'profile',
                  builder: (context, state) => const ProfilePage(),
                ),
              ],
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemBackground,
        child: Center(child: Text('Page not found!')),
      ),
    );
  }
}

/// Helper class converting a Stream (Cubit/Bloc) into a Listenable for GoRouter
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.listen((dynamic _) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
