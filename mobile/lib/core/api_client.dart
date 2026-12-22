import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'token_storage.dart';
import 'constants.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, dynamic>? data;
  ApiException(this.message, [this.statusCode, this.code, this.data]);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiClient {
  static const Duration timeoutDuration = Duration(seconds: 20);
  static String? _resolvedBaseUrl;

  static Future<String> getBaseUrl() async {
    if (_resolvedBaseUrl != null && _resolvedBaseUrl!.isNotEmpty) {
      return _resolvedBaseUrl!;
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.keyBaseUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    // First-run discovery: probe 127.0.0.1 (USB adb reverse) and 10.0.2.2 (Emulator) in parallel
    final discovered = await probeFirstReachable(
      <String>{AppConstants.defaultBaseUrl, ...AppConstants.fallbackBaseUrls}.toList(),
      timeout: const Duration(milliseconds: 2200),
    );
    if (discovered != null) {
      _resolvedBaseUrl = discovered;
      await prefs.setString(AppConstants.keyBaseUrl, discovered);
      return discovered;
    }
    return AppConstants.defaultBaseUrl;
  }

  static void clearCachedBaseUrl() {
    _resolvedBaseUrl = null;
  }

  /// Probes all candidate backend URLs in parallel against `/api/health?fast=1`
  /// and resolves as soon as the first reachable backend answers HTTP 200.
  static Future<String?> probeFirstReachable(
    List<String> candidates, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final cleanCandidates = candidates.where((c) => c.trim().isNotEmpty).toSet().toList();
    if (cleanCandidates.isEmpty) return null;

    final completer = Completer<String?>();
    var remaining = cleanCandidates.length;

    for (final candidate in cleanCandidates) {
      () async {
        try {
          final health = await http
              .get(Uri.parse('$candidate/api/health?fast=1'))
              .timeout(timeout);
          if (health.statusCode == 200 && !completer.isCompleted) {
            completer.complete(candidate);
          }
        } catch (_) {
        } finally {
          remaining--;
          if (remaining == 0 && !completer.isCompleted) {
            completer.complete(null);
          }
        }
      }();
    }
    return completer.future;
  }

  static Future<String?> _autoResolveReachableBaseUrl(String failedUrl) async {
    final candidates = <String>[
      if (AppConstants.defaultBaseUrl != failedUrl) AppConstants.defaultBaseUrl,
      ...AppConstants.fallbackBaseUrls.where((u) => u != failedUrl),
    ];
    final winner = await probeFirstReachable(candidates, timeout: const Duration(seconds: 3));
    if (winner != null) {
      _resolvedBaseUrl = winner;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.keyBaseUrl, winner);
      return winner;
    }
    return null;
  }

  static Future<String?> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(AppConstants.keyDeviceId);
    if (id == null) {
      id = 'dev_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(AppConstants.keyDeviceId, id);
    }
    return id;
  }

  static const Set<String> _publicNoAuthEndpoints = {
    '/api/auth/otp/send',
    '/api/auth/otp/verify',
    '/api/legal/policies',
    '/api/health',
  };

  static Future<http.Response> _sendWithFallback(
    Future<http.Response> Function(String root) sender,
  ) async {
    final baseUrl = await getBaseUrl();
    try {
      final res = await sender(baseUrl).timeout(timeoutDuration);
      _resolvedBaseUrl = baseUrl;
      return res;
    } on TimeoutException {
      final fallback = await _autoResolveReachableBaseUrl(baseUrl);
      if (fallback != null) {
        return await sender(fallback).timeout(timeoutDuration);
      }
      rethrow;
    } on SocketException {
      final fallback = await _autoResolveReachableBaseUrl(baseUrl);
      if (fallback != null) {
        return await sender(fallback).timeout(timeoutDuration);
      }
      rethrow;
    } on http.ClientException {
      final fallback = await _autoResolveReachableBaseUrl(baseUrl);
      if (fallback != null) {
        return await sender(fallback).timeout(timeoutDuration);
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? queryParams}) async {
    Uri buildUri(String root) {
      var uri = Uri.parse('$root$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      return uri;
    }

    final includeAuth = !_publicNoAuthEndpoints.contains(endpoint);
    try {
      final response = await _sendWithFallback(
        (root) async => await http.get(
          buildUri(root),
          headers: await _headers(includeAuth: includeAuth),
        ),
      );
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please check your connection and try again.');
    } on SocketException {
      throw ApiException('Cannot reach the server. Please check your internet connection and retry.');
    } on http.ClientException {
      throw ApiException('Network connection failed. Please retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('An unexpected connection error occurred: $e');
    }
  }

  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> body, {Map<String, String>? queryParams}) async {
    Uri buildUri(String root) {
      var uri = Uri.parse('$root$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      return uri;
    }

    final deviceId = await getDeviceId();
    final fullBody = Map<String, dynamic>.from(body);
    if (!fullBody.containsKey('device_id')) {
      fullBody['device_id'] = deviceId;
    }
    final includeAuth = !_publicNoAuthEndpoints.contains(endpoint);
    final headers = await _headers(json: true, includeAuth: includeAuth);
    final encodedBody = jsonEncode(fullBody);

    try {
      final response = await _sendWithFallback(
        (root) => http.post(buildUri(root), headers: headers, body: encodedBody),
      );
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Server took too long to respond. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check your internet connection and retry.');
    } on http.ClientException {
      throw ApiException('Network connection failed. Please retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request error: $e');
    }
  }

  static Future<Map<String, dynamic>> patch(String endpoint, Map<String, dynamic> body, {Map<String, String>? queryParams}) async {
    Uri buildUri(String root) {
      var uri = Uri.parse('$root$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      return uri;
    }

    final headers = await _headers(json: true);
    final encodedBody = jsonEncode(body);

    try {
      final response = await _sendWithFallback(
        (root) => http.patch(buildUri(root), headers: headers, body: encodedBody),
      );
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check backend connection.');
    } on http.ClientException {
      throw ApiException('Network connection failed. Please retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request error: $e');
    }
  }

  static Future<Map<String, dynamic>> delete(String endpoint, {Map<String, String>? queryParams}) async {
    Uri buildUri(String root) {
      var uri = Uri.parse('$root$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      return uri;
    }

    try {
      final response = await _sendWithFallback(
        (root) async => await http.delete(buildUri(root), headers: await _headers()),
      );
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check backend connection.');
    } on http.ClientException {
      throw ApiException('Network connection failed. Please retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request error: $e');
    }
  }

  static Future<Map<String, dynamic>> postMultipart(
    String endpoint,
    String fieldName,
    File file, {
    Map<String, String>? fields,
  }) async {
    if (!await file.exists()) {
      throw ApiException('Selected image file could not be found.');
    }
    final sizeBytes = await file.length();
    if (sizeBytes <= 0) {
      throw ApiException('Selected image file is empty.');
    }
    if (sizeBytes > 5 * 1024 * 1024) {
      throw ApiException('Image exceeds the 5 MB upload limit. Please select a smaller photo.');
    }

    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl$endpoint');

    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(await _headers());
      if (fields != null) {
        request.fields.addAll(fields);
      }
      final deviceId = await getDeviceId();
      request.fields['device_id'] = deviceId ?? '';

      final multipartFile = await http.MultipartFile.fromPath(fieldName, file.path);
      request.files.add(multipartFile);

      final streamedResponse = await request.send().timeout(const Duration(seconds: 40));
      final response = await http.Response.fromStream(streamedResponse);
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Upload timed out. Please check your connection and try again.');
    } on SocketException {
      throw ApiException('Server unreachable while uploading image.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Image upload error: $e');
    }
  }

  static Future<Map<String, String>> _headers({bool json = false, bool includeAuth = true}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (!includeAuth) return headers;
    String? token;
    try {
      if (Firebase.apps.isNotEmpty) {
        final fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser != null) {
          token = await fbUser.getIdToken();
          if (token != null && token.isNotEmpty) {
            await TokenStorage.write(token);
          }
        }
      }
    } catch (_) {}
    token ??= await TokenStorage.read();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Map<String, dynamic> _processResponse(http.Response response) {
    try {
      final Map<String, dynamic> jsonBody = jsonDecode(utf8.decode(response.bodyBytes));
      final code = jsonBody['code'] as String?;
      final data = jsonBody['data'] is Map<String, dynamic>
          ? jsonBody['data'] as Map<String, dynamic>
          : null;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (jsonBody['success'] == true) {
          return jsonBody;
        } else {
          throw ApiException(
            jsonBody['error'] ?? 'Server reported an error',
            response.statusCode,
            code,
            data,
          );
        }
      } else {
        throw ApiException(
          jsonBody['error'] ?? 'Server error (${response.statusCode})',
          response.statusCode,
          code,
          data,
        );
      }
    } on FormatException {
      throw ApiException('Invalid response format from server (${response.statusCode})', response.statusCode);
    }
  }
}
