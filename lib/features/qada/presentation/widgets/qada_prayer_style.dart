import 'package:flutter/cupertino.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

/// How each prayer is named and drawn.
extension QadaPrayerStyle on QadaPrayer {
  String get label => switch (this) {
    QadaPrayer.fajr => 'Fajr',
    QadaPrayer.dhuhr => 'Dhuhr',
    QadaPrayer.asr => 'Asr',
    QadaPrayer.maghrib => 'Maghrib',
    QadaPrayer.isha => 'Isha',
    QadaPrayer.witr => 'Witr',
  };

  String get arabic => switch (this) {
    QadaPrayer.fajr => 'الفجر',
    QadaPrayer.dhuhr => 'الظهر',
    QadaPrayer.asr => 'العصر',
    QadaPrayer.maghrib => 'المغرب',
    QadaPrayer.isha => 'العشاء',
    QadaPrayer.witr => 'الوتر',
  };

  IconData get icon => switch (this) {
    QadaPrayer.fajr => CupertinoIcons.sunrise,
    QadaPrayer.dhuhr => CupertinoIcons.sun_max,
    QadaPrayer.asr => CupertinoIcons.sun_haze,
    QadaPrayer.maghrib => CupertinoIcons.sunset,
    QadaPrayer.isha => CupertinoIcons.moon_stars,
    QadaPrayer.witr => CupertinoIcons.moon,
  };

  /// The pastel of the time of day: dawn butter, noon sky, afternoon sage,
  /// sunset blush, night lavender.
  Color tint(AppColors colors) => switch (this) {
    QadaPrayer.fajr => colors.butter,
    QadaPrayer.dhuhr => colors.sky,
    QadaPrayer.asr => colors.sage,
    QadaPrayer.maghrib => colors.blush,
    QadaPrayer.isha => colors.lavender,
    QadaPrayer.witr => colors.lavender,
  };
}

/// Thousands separated with a thin space: 1 240.
String formatCount(int value) {
  final digits = '$value';
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
