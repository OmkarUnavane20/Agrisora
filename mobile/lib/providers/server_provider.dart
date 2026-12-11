import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class ServerProvider with ChangeNotifier {
  String _baseUrl = AppConstants.defaultBaseUrl;
  bool _isConnecting = false;
  bool? _lastCheckSuccess;

  String get baseUrl => _baseUrl;
  bool get isConnecting => _isConnecting;
  bool? get lastCheckSuccess => _lastCheckSuccess;

  ServerProvider() {
    loadBaseUrl();
  }

  Future<void> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(AppConstants.keyBaseUrl) ?? AppConstants.defaultBaseUrl;
    notifyListeners();
  }

  static bool isValidServerUrl(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<bool> updateBaseUrl(String newUrl) async {
    var trimmed = newUrl.trim();
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!isValidServerUrl(trimmed)) {
      return false;
    }
    _baseUrl = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyBaseUrl, _baseUrl);
    notifyListeners();
    return true;
  }

  Future<bool> testConnection() async {
    _isConnecting = true;
    _lastCheckSuccess = null;
    notifyListeners();

    try {
      final uri = Uri.parse('$_baseUrl/api/health');
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(utf8.decode(res.bodyBytes));
        _lastCheckSuccess = body['success'] == true;
      } else {
        _lastCheckSuccess = false;
      }
    } catch (_) {
      _lastCheckSuccess = false;
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
    return _lastCheckSuccess ?? false;
  }
}
