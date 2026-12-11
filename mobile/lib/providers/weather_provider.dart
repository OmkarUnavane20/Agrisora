import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../core/api_client.dart';

class WeatherProvider with ChangeNotifier {
  Map<String, dynamic>? _weatherData;
  bool _isLoading = false;
  String? _errorMessage;
  String? _locationNotice;
  double _currentLat = 19.9975;
  double _currentLon = 73.7898;

  Map<String, dynamic>? get weatherData => _weatherData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get locationNotice => _locationNotice;
  double get currentLat => _currentLat;
  double get currentLon => _currentLon;

  Future<void> fetchWeather({String lang = 'en', bool requestGps = false}) async {
    _isLoading = true;
    _errorMessage = null;
    if (requestGps) {
      _locationNotice = null;
    }
    notifyListeners();

    if (requestGps) {
      await _detectLocation();
    }

    try {
      final res = await ApiClient.get('/api/weather', queryParams: {
        'lat': _currentLat.toString(),
        'lon': _currentLon.toString(),
        'lang': lang,
      });

      if (res['success'] == true) {
        _weatherData = res['data'];
      } else {
        _errorMessage = res['error'] ?? 'Could not load weather';
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _detectLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _locationNotice = 'Location services (GPS) are turned off. Showing default regional weather.';
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _locationNotice = 'Location permission denied. Showing default regional weather.';
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        _locationNotice = 'Location permission permanently denied in device settings. Showing default weather.';
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _currentLat = pos.latitude;
      _currentLon = pos.longitude;
      _locationNotice = null;
    } catch (_) {
      _locationNotice = 'Could not acquire GPS fix in time. Showing regional weather.';
    }
  }
}
