import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `true` = night theme, which is the default until the user switches.
@lazySingleton
class ThemeCubit extends Cubit<bool> {
  static const _key = 'night_theme';

  final SharedPreferences _prefs;

  ThemeCubit(this._prefs) : super(_prefs.getBool(_key) ?? true);

  void setNight(bool isNight) {
    emit(isNight);
    _prefs.setBool(_key, isNight);
  }

  void toggle() => setNight(!state);
}
