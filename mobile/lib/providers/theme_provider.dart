import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  bool _isInitialized = false;
  bool _hasExplicitChange = false;
  Future<void>? _loadFuture;

  ThemeMode get themeMode => _themeMode;
  bool get isInitialized => _isInitialized;

  String get themeModeKey {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  ThemeProvider() {
    loadSavedTheme();
  }

  Future<void> loadSavedTheme() {
    return _loadFuture ??= _loadSavedThemeInternal();
  }

  Future<void> _loadSavedThemeInternal() async {
    final prefs = await SharedPreferences.getInstance();
    if (!_hasExplicitChange) {
      final saved = prefs.getString(AppConstants.keyThemeMode);
      if (saved == 'light') {
        _themeMode = ThemeMode.light;
      } else if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _hasExplicitChange = true;
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(AppConstants.keyThemeMode, value);
  }
}
