import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_app/core/navigation/app_nav_bar.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

class MainShellScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: context.colors.background,
      child: Column(
        children: [
          // The nav bar owns the bottom safe area, so tabs only handle the top.
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: navigationShell,
            ),
          ),
          AppNavBar(
            currentIndex: navigationShell.currentIndex,
            onTap: (index) => navigationShell.goBranch(
              index,
              // Tapping the active tab again pops it back to its root.
              initialLocation: index == navigationShell.currentIndex,
            ),
          ),
        ],
      ),
    );
  }
}
