import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// BLoC Cubit that manages and persists the app's [ThemeMode] across restarts.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({
    required SharedPreferences prefs,
    ThemeMode initialMode = ThemeMode.system,
  })  : _prefs = prefs,
        super(initialMode);

  static const String _storageKey = 'app_theme_mode';

  final SharedPreferences _prefs;

  /// Loads the persisted [ThemeMode] before `runApp()` so there is no flash.
  static Future<ThemeCubit> create() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    return ThemeCubit(
      prefs: prefs,
      initialMode: _decode(saved),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    emit(mode);
    await _prefs.setString(_storageKey, _encode(mode));
  }

  static String _encode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode _decode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}
