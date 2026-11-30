import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/theme/app_styles.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem(this.icon, this.activeIcon, this.label);
}

/// Bottom bar that sits below the page content (never on top of it),
/// so no screen needs extra bottom padding to stay visible.
class AppNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppNavBar({super.key, required this.currentIndex, required this.onTap});

  // Order must match the branches in AppRouter.
  static const _items = [
    _NavItem(CupertinoIcons.house, CupertinoIcons.house_fill, 'Home'),
    _NavItem(CupertinoIcons.book, CupertinoIcons.book_fill, 'Quran'),
    _NavItem(
      CupertinoIcons.moon_stars,
      CupertinoIcons.moon_stars_fill,
      'Stories',
    ),
    _NavItem(CupertinoIcons.person, CupertinoIcons.person_fill, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62.h,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: _items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.accent : colors.inkSoft;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: 56.r,
              height: 30.r,
              decoration: BoxDecoration(
                color: selected
                    ? colors.sage
                    : colors.sage.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(15.r),
              ),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                size: 20.r,
                color: color,
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              item.label,
              style: context.text.caption.copyWith(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
