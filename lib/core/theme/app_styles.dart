import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// Pastel palette in two moods: warm paper by day, calm night sky by night.
/// Pastel fills (sage, sky, ...) become deep muted tints in the dark theme.
class AppColors {
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color line;
  final Color ink;
  final Color inkSoft;

  /// Buttons, active icons and highlights; [onAccent] is text on top of it.
  final Color accent;
  final Color onAccent;

  /// Soft light at the top of every screen: sunrise by day, moonlight by night.
  final Color glow;

  final Color sage;
  final Color sky;
  final Color lavender;
  final Color butter;
  final Color blush;
  final Color rose;

  const AppColors({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.accent,
    required this.onAccent,
    required this.glow,
    required this.sage,
    required this.sky,
    required this.lavender,
    required this.butter,
    required this.blush,
    required this.rose,
  });

  bool get isDark => brightness == Brightness.dark;

  List<Color> get pastels => [sage, sky, lavender, butter, blush];

  /// Dawn: a warm sunrise sky, richer pastels and a deeper emerald accent.
  static const light = AppColors(
    brightness: Brightness.light,
    background: Color(0xFFFCF4EA),
    surface: Color(0xFFFFFDF8),
    line: Color(0xFFEFE2D0),
    ink: Color(0xFF2A332E),
    inkSoft: Color(0xFF6E756F),
    accent: Color(0xFF3C7A62),
    onAccent: Color(0xFFFFFDF8),
    glow: Color(0xB3FFDDA0),
    sage: Color(0xFFD6E8D3),
    sky: Color(0xFFD4E6F3),
    lavender: Color(0xFFE5DCF5),
    butter: Color(0xFFFAE8C2),
    blush: Color(0xFFF8DBD3),
    rose: Color(0xFFA55E4C),
  );

  static const dark = AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF101418),
    surface: Color(0xFF191E23),
    line: Color(0xFF272D33),
    ink: Color(0xFFECE6DA),
    inkSoft: Color(0xFF939B96),
    accent: Color(0xFFA8C6A2),
    onAccent: Color(0xFF14201A),
    glow: Color(0x406E8FA8),
    sage: Color(0xFF1F2B25),
    sky: Color(0xFF1B2630),
    lavender: Color(0xFF242233),
    butter: Color(0xFF2B2719),
    blush: Color(0xFF2F2325),
    rose: Color(0xFFE2AE9F),
  );
}

class AppText {
  final TextStyle display;
  final TextStyle title;
  final TextStyle body;
  final TextStyle caption;

  /// Small uppercase eyebrow above headings.
  final TextStyle label;

  /// Translations and story text.
  final TextStyle reading;

  /// Scheherazade New renders the Uthmani marks returned by the API
  /// in a single colour (Amiri Quran paints tajweed marks in red/blue).
  final TextStyle arabic;

  AppText(AppColors c)
    : display = GoogleFonts.cormorantGaramond(
        color: c.ink,
        fontSize: 36.sp,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
      title = GoogleFonts.cormorantGaramond(
        color: c.ink,
        fontSize: 23.sp,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
      body = GoogleFonts.dmSans(color: c.ink, fontSize: 15.sp, height: 1.4),
      caption = GoogleFonts.dmSans(
        color: c.inkSoft,
        fontSize: 13.sp,
        height: 1.4,
      ),
      label = GoogleFonts.dmSans(
        color: c.inkSoft,
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6.sp,
      ),
      reading = GoogleFonts.lora(color: c.ink, fontSize: 16.5.sp, height: 1.6),
      arabic = GoogleFonts.scheherazadeNew(
        color: c.ink,
        fontSize: 26.sp,
        height: 1.9,
      );
}

class AppThemeData {
  final AppColors colors;
  final AppText text;

  AppThemeData._(this.colors) : text = AppText(colors);

  /// Created inside `ScreenUtilInit` rather than cached, so font sizes
  /// follow the current screen, including after a rotation.
  factory AppThemeData.light() => AppThemeData._(AppColors.light);
  factory AppThemeData.dark() => AppThemeData._(AppColors.dark);

  CupertinoThemeData get cupertino => CupertinoThemeData(
    brightness: colors.brightness,
    primaryColor: colors.accent,
    scaffoldBackgroundColor: colors.background,
    barBackgroundColor: colors.surface,
    textTheme: CupertinoTextThemeData(
      textStyle: text.body,
      primaryColor: colors.accent,
    ),
  );
}

/// Makes the active theme available to every widget via `context.colors`
/// and `context.text`.
class AppTheme extends InheritedWidget {
  final AppThemeData data;

  const AppTheme({super.key, required this.data, required super.child});

  static AppThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTheme>()!.data;

  @override
  bool updateShouldNotify(AppTheme oldWidget) => data != oldWidget.data;
}

extension AppThemeContext on BuildContext {
  AppColors get colors => AppTheme.of(this).colors;
  AppText get text => AppTheme.of(this).text;
}
