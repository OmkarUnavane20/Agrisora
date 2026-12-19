import 'package:flutter/material.dart';

class AppConstants {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  // Default URL for Android Emulator (10.0.2.2 accesses host machine localhost),
  // overridable at build time with --dart-define=API_BASE_URL=...
  static String get defaultBaseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : 'http://10.0.2.2:5000';

  static const List<String> fallbackBaseUrls = [
    'http://127.0.0.1:5000',
    'http://10.0.2.2:5000',
  ];
  
  // SharedPreferences Keys
  static const String keyLanguage = 'selected_language';
  static const String keyBaseUrl = 'backend_base_url';
  static const String keyDeviceId = 'device_id';
  static const String keyThemeMode = 'selected_theme_mode';

  // Supported Locales
  static const List<Locale> supportedLocales = [
    Locale('en'), // English
    Locale('mr'), // Marathi
    Locale('hi'), // Hindi
  ];
}
