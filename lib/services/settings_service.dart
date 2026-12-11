import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small notebook of key-value settings that survives closing the app.
class SettingsService {
  SettingsService._();

  static const _darkKey = 'dark_mode';

  /// MaterialApp listens to this, so the whole app changes theme at once.
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.light,
  );

  /// Call once in main() BEFORE runApp, so the saved theme applies at start.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      themeMode.value = (prefs.getBool(_darkKey) ?? false)
          ? ThemeMode.dark
          : ThemeMode.light;
    } catch (_) {
      // keep light mode if storage fails
    }
  }

  static Future<void> setDark(bool on) async {
    themeMode.value = on ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkKey, on);
    } catch (_) {
      // theme still changes for this session
    }
  }
}
