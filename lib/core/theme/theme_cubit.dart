import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const _kThemeKey = 'bookhive_theme_mode';

  ThemeCubit() : super(ThemeMode.light);

  Future<void> loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = ThemeMode.values.asNameMap()[prefs.getString(_kThemeKey)];
    if (saved != null && !isClosed) emit(saved);
  }

  Future<void> toggleTheme() =>
      setTheme(state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, mode.name);
  }
}
