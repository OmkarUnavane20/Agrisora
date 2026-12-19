import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../core/constants.dart';

class ServerProvider with ChangeNotifier {
  String _baseUrl = AppConstants.defaultBaseUrl;
  bool _isConnecting = false;
  bool? _lastCheckSuccess;
  String? _lastErrorDetail;

  String get baseUrl => _baseUrl;
  bool get isConnecting => _isConnecting;
  bool? get lastCheckSuccess => _lastCheckSuccess;
  String? get lastErrorDetail => _lastErrorDetail;

  ServerProvider() {
    loadBaseUrl();
  }

  Future<void> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(AppConstants.keyBaseUrl) ?? AppConstants.defaultBaseUrl;
    notifyListeners();
  }

  static String normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isNotEmpty && !trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static bool isValidServerUrl(String url) {
    final normalized = normalizeUrl(url);
    final uri = Uri.tryParse(normalized);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<bool> updateBaseUrl(String newUrl) async {
    final normalized = normalizeUrl(newUrl);
    if (!isValidServerUrl(normalized)) {
      _lastCheckSuccess = false;
      _lastErrorDetail = 'Enter a valid server URL, e.g. http://127.0.0.1:5000';
      notifyListeners();
      return false;
    }
    _baseUrl = normalized;
    ApiClient.clearCachedBaseUrl();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyBaseUrl, _baseUrl);
    notifyListeners();
    return true;
  }

  Future<bool> _probeHealth(String rootUrl, {Duration timeout = const Duration(seconds: 12)}) async {
    final uri = Uri.parse('$rootUrl/api/health');
    final res = await http.get(uri).timeout(timeout);
    if (res.statusCode == 200) {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return body['success'] == true;
    }
    throw HttpException('Server returned HTTP ${res.statusCode}');
  }

  Future<bool> testConnection([String? candidateUrl]) async {
    _isConnecting = true;
    _lastCheckSuccess = null;
    _lastErrorDetail = null;
    notifyListeners();

    if (candidateUrl != null && candidateUrl.trim().isNotEmpty) {
      final valid = await updateBaseUrl(candidateUrl);
      if (!valid) {
        _isConnecting = false;
        notifyListeners();
        return false;
      }
    }

    try {
      _lastCheckSuccess = await _probeHealth(_baseUrl);
      if (_lastCheckSuccess != true) {
        _lastErrorDetail = 'Server health check returned success=false at $_baseUrl';
      }
    } on TimeoutException {
      _lastCheckSuccess = false;
      _lastErrorDetail =
          'Timed out reaching $_baseUrl. On a USB phone run "adb reverse tcp:5000 tcp:5000" and use 127.0.0.1:5000, or use your PC Wi-Fi IP.';
    } on SocketException catch (e) {
      _lastCheckSuccess = false;
      _lastErrorDetail =
          'Cannot reach $_baseUrl (${e.message}). Ensure backend is running on port 5000; on USB phone run "adb reverse tcp:5000 tcp:5000".';
    } catch (e) {
      _lastCheckSuccess = false;
      _lastErrorDetail = 'Connection error at $_baseUrl: $e';
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
    return _lastCheckSuccess ?? false;
  }

  Future<String?> autoDetectConnection([String? currentInput]) async {
    _isConnecting = true;
    _lastCheckSuccess = null;
    _lastErrorDetail = null;
    notifyListeners();

    final candidates = <String>[];
    void addCandidate(String raw) {
      final norm = normalizeUrl(raw);
      if (isValidServerUrl(norm) && !candidates.contains(norm)) {
        candidates.add(norm);
      }
    }

    if (currentInput != null && currentInput.trim().isNotEmpty) {
      addCandidate(currentInput);
    }
    addCandidate(_baseUrl);
    for (final fb in AppConstants.fallbackBaseUrls) {
      addCandidate(fb);
    }
    if (!candidates.contains(AppConstants.defaultBaseUrl)) {
      addCandidate(AppConstants.defaultBaseUrl);
    }

    for (final candidate in candidates) {
      try {
        final ok = await _probeHealth(candidate, timeout: const Duration(seconds: 5));
        if (ok) {
          await updateBaseUrl(candidate);
          _lastCheckSuccess = true;
          _lastErrorDetail = null;
          _isConnecting = false;
          notifyListeners();
          return candidate;
        }
      } catch (_) {}
    }

    _lastCheckSuccess = false;
    _lastErrorDetail =
        'No reachable backend found (${candidates.join(', ')}). Ensure Python server is running on port 5000 and USB "adb reverse tcp:5000 tcp:5000" or PC Wi-Fi IP is configured.';
    _isConnecting = false;
    notifyListeners();
    return null;
  }
}
