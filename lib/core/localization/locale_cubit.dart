import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global Cubit managing active app locale (English, French, Arabic RTL).
class LocaleCubit extends Cubit<Locale> {
  static const _kLocaleKey = 'bookhive_locale_code';

  LocaleCubit() : super(const Locale('en'));

  Future<void> loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLocaleKey);
    if (code != null && ['en', 'fr', 'ar'].contains(code)) {
      emit(Locale(code));
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (!['en', 'fr', 'ar'].contains(locale.languageCode)) return;
    emit(locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, locale.languageCode);
  }
}
