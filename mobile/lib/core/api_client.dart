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
  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiClient {
  static const Duration timeoutDuration = Duration(seconds: 20);

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyBaseUrl) ?? AppConstants.defaultBaseUrl;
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

  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? queryParams}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    try {
      final response = await http.get(uri, headers: await _headers()).timeout(timeoutDuration);
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please check your connection and try again.');
    } on SocketException {
      throw ApiException('Cannot reach the server. Please verify your internet or backend IP address in Settings.');
    } on http.ClientException {
      throw ApiException('Network connection failed. Please retry.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('An unexpected connection error occurred: $e');
    }
  }

  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> body, {Map<String, String>? queryParams}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    try {
      final deviceId = await getDeviceId();
      final fullBody = Map<String, dynamic>.from(body);
      if (!fullBody.containsKey('device_id')) {
        fullBody['device_id'] = deviceId;
      }

      final response = await http.post(
        uri,
        headers: await _headers(json: true),
        body: jsonEncode(fullBody),
      ).timeout(timeoutDuration);
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Server took too long to respond. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check backend connection.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request error: $e');
    }
  }

  static Future<Map<String, dynamic>> patch(String endpoint, Map<String, dynamic> body, {Map<String, String>? queryParams}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    try {
      final response = await http.patch(
        uri,
        headers: await _headers(json: true),
        body: jsonEncode(body),
      ).timeout(timeoutDuration);
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check backend connection.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request error: $e');
    }
  }

  static Future<Map<String, dynamic>> delete(String endpoint, {Map<String, String>? queryParams}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    try {
      final response = await http.delete(
        uri,
        headers: await _headers(),
      ).timeout(timeoutDuration);
      return _processResponse(response);
    } on TimeoutException {
      throw ApiException('Request timed out. Please retry.');
    } on SocketException {
      throw ApiException('Server unreachable. Please check backend connection.');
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

  static Future<Map<String, String>> _headers({bool json = false}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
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
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (jsonBody['success'] == true) {
          return jsonBody;
        } else {
          throw ApiException(jsonBody['error'] ?? 'Server reported an error', response.statusCode);
        }
      } else {
        throw ApiException(jsonBody['error'] ?? 'Server error (${response.statusCode})', response.statusCode);
      }
    } on FormatException {
      throw ApiException('Invalid response format from server (${response.statusCode})', response.statusCode);
    }
  }
}
