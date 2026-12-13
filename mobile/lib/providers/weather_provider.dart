import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';

enum WeatherLocationIssue {
  none,
  gpsDisabled,
  permissionDenied,
  permissionDeniedForever,
  locationTimeout,
}

class WeatherProvider with ChangeNotifier {
  static const String _prefWeatherCache = 'hyperlocal_weather_cache_v1';
  static const double _movementInvalidationMeters = 500.0;
  static const Duration _clientCacheTtl = Duration(minutes: 10);

  Map<String, dynamic>? _weatherData;
  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;
  WeatherLocationIssue _locationIssue = WeatherLocationIssue.none;
  double? _currentLat;
  double? _currentLon;
  DateTime? _lastUpdated;

  final Future<bool> Function()? _isLocationServiceEnabled;
  final Future<LocationPermission> Function()? _checkPermission;
  final Future<LocationPermission> Function()? _requestPermission;
  final Future<Position> Function()? _getCurrentPosition;
  final Future<Position?> Function()? _getLastKnownPosition;
  final Future<Map<String, dynamic>> Function(double lat, double lon, String lang, bool force)?
      _weatherFetcher;

  WeatherProvider({
    Future<bool> Function()? isLocationServiceEnabled,
    Future<LocationPermission> Function()? checkPermission,
    Future<LocationPermission> Function()? requestPermission,
    Future<Position> Function()? getCurrentPosition,
    Future<Position?> Function()? getLastKnownPosition,
    Future<Map<String, dynamic>> Function(double lat, double lon, String lang, bool force)?
        weatherFetcher,
  })  : _isLocationServiceEnabled = isLocationServiceEnabled,
        _checkPermission = checkPermission,
        _requestPermission = requestPermission,
        _getCurrentPosition = getCurrentPosition,
        _getLastKnownPosition = getLastKnownPosition,
        _weatherFetcher = weatherFetcher;

  Map<String, dynamic>? get weatherData => _weatherData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;
  WeatherLocationIssue get locationIssue => _locationIssue;
  double? get currentLat => _currentLat;
  double? get currentLon => _currentLon;
  DateTime? get lastUpdated => _lastUpdated;

  bool get hasLocationIssue => _locationIssue != WeatherLocationIssue.none;

  // Kept for backwards compatibility with existing callers checking nullable string notice
  String? get locationNotice {
    switch (_locationIssue) {
      case WeatherLocationIssue.none:
        return null;
      case WeatherLocationIssue.gpsDisabled:
        return 'GPS is turned off. Please enable location services for local village weather.';
      case WeatherLocationIssue.permissionDenied:
        return 'Location permission denied. Allow location access for local weather.';
      case WeatherLocationIssue.permissionDeniedForever:
        return 'Location permission is permanently denied in device settings.';
      case WeatherLocationIssue.locationTimeout:
        return 'Could not acquire GPS coordinates. Ensure clear sky view and retry.';
    }
  }

  /// Fetches genuine GPS-coordinate weather, invalidating old cache on movement > 500m.
  Future<void> fetchWeather({
    String lang = 'en',
    bool requestGps = true,
    bool forceRefresh = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    final prevLat = _currentLat;
    final prevLon = _currentLon;

    if (requestGps || _currentLat == null || _currentLon == null) {
      await _detectGpsLocation();
    }

    // Load persisted cache only if coordinates exist & farmer hasn't moved
    if (_weatherData == null && _currentLat != null && _currentLon != null) {
      await _restoreValidCacheIfUnmoved(_currentLat!, _currentLon!, lang);
    }

    if (_currentLat == null || _currentLon == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    final double lat = _currentLat!;
    final double lon = _currentLon!;

    // Detect farmer relocation (> 500m) and invalidate stale cached weather immediately
    bool movedSignificantly = false;
    if (prevLat != null && prevLon != null) {
      final movedMeters = Geolocator.distanceBetween(prevLat, prevLon, lat, lon);
      if (movedMeters > _movementInvalidationMeters) {
        movedSignificantly = true;
        _weatherData = null;
        _lastUpdated = null;
        notifyListeners();
      }
    }

    // Skip redundant network call if fresh cache matches same coordinates, same lang & not forced
    if (!forceRefresh && !movedSignificantly && _isMemoryCacheValid(lat, lon, lang)) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final res = _weatherFetcher != null
          ? await _weatherFetcher(lat, lon, lang, forceRefresh || movedSignificantly)
          : await ApiClient.get(
              '/api/weather/current',
              queryParams: {
                'lat': lat.toStringAsFixed(6),
                'lon': lon.toStringAsFixed(6),
                'lang': lang,
                if (forceRefresh || movedSignificantly) 'force': 'true',
              },
            );

      if (res['success'] == true && res['data'] is Map) {
        final payload = Map<String, dynamic>.from(res['data'] as Map);
        payload['_cached_lang'] = lang;
        _weatherData = payload;
        _lastUpdated = DateTime.tryParse(payload['updated_at']?.toString() ?? '') ?? DateTime.now();
        _errorMessage = null;
        _errorCode = null;
        await _persistCache(lat, lon, lang, payload);
      } else {
        _errorMessage = res['error']?.toString() ?? 'Could not load hyperlocal weather.';
        _errorCode = res['error_code']?.toString();
      }
    } catch (e) {
      _errorMessage = e.toString();
      _errorCode = 'network_error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Explicit manual location & weather refresh triggered by user button.
  Future<void> refreshLocationAndWeather({String lang = 'en'}) async {
    await fetchWeather(lang: lang, requestGps: true, forceRefresh: true);
  }

  Future<void> openGpsSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }

  Future<void> openPermissionSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  Future<void> _detectGpsLocation() async {
    try {
      final serviceEnabled = _isLocationServiceEnabled != null
          ? await _isLocationServiceEnabled()
          : await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _locationIssue = WeatherLocationIssue.gpsDisabled;
        return;
      }

      LocationPermission permission = _checkPermission != null
          ? await _checkPermission()
          : await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = _requestPermission != null
            ? await _requestPermission()
            : await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _locationIssue = WeatherLocationIssue.permissionDenied;
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _locationIssue = WeatherLocationIssue.permissionDeniedForever;
        return;
      }

      Position pos;
      try {
        pos = _getCurrentPosition != null
            ? await _getCurrentPosition()
            : await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  timeLimit: Duration(seconds: 15),
                ),
              );
      } catch (_) {
        final fallbackPos = _getLastKnownPosition != null
            ? await _getLastKnownPosition()
            : await Geolocator.getLastKnownPosition();
        if (fallbackPos == null) {
          _locationIssue = WeatherLocationIssue.locationTimeout;
          return;
        }
        pos = fallbackPos;
      }

      _currentLat = pos.latitude;
      _currentLon = pos.longitude;
      _locationIssue = WeatherLocationIssue.none;
    } catch (_) {
      _locationIssue = WeatherLocationIssue.locationTimeout;
    }
  }

  bool _isMemoryCacheValid(double lat, double lon, String lang) {
    if (_weatherData == null || _lastUpdated == null) return false;
    final cachedLang = _weatherData!['_cached_lang']?.toString();
    if (cachedLang != lang) return false;
    final cachedLat = (_weatherData!['lat'] as num?)?.toDouble();
    final cachedLon = (_weatherData!['lon'] as num?)?.toDouble();
    if (cachedLat == null || cachedLon == null) return false;
    final distance = Geolocator.distanceBetween(cachedLat, cachedLon, lat, lon);
    if (distance > _movementInvalidationMeters) return false;
    return DateTime.now().difference(_lastUpdated!) < _clientCacheTtl;
  }

  Future<void> _persistCache(
    double lat,
    double lon,
    String lang,
    Map<String, dynamic> data,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefWeatherCache,
        jsonEncode({
          'lat': lat,
          'lon': lon,
          'lang': lang,
          'saved_at': DateTime.now().toIso8601String(),
          'data': data,
        }),
      );
    } catch (_) {}
  }

  Future<void> _restoreValidCacheIfUnmoved(double lat, double lon, String lang) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefWeatherCache);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final cLat = (decoded['lat'] as num?)?.toDouble();
      final cLon = (decoded['lon'] as num?)?.toDouble();
      final cLang = decoded['lang']?.toString();
      final savedAt = DateTime.tryParse(decoded['saved_at']?.toString() ?? '');
      final payload = decoded['data'];
      if (cLat == null || cLon == null || savedAt == null || payload is! Map) return;

      final distance = Geolocator.distanceBetween(cLat, cLon, lat, lon);
      if (distance > _movementInvalidationMeters) {
        // Farmer moved to another village/area: clear stale weather cache
        await prefs.remove(_prefWeatherCache);
        return;
      }
      if (cLang == lang && DateTime.now().difference(savedAt) < _clientCacheTtl) {
        _weatherData = Map<String, dynamic>.from(payload);
        _lastUpdated = savedAt;
      }
    } catch (_) {}
  }
}
