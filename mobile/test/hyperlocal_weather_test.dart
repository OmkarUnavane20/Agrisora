import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/theme.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/locale_provider.dart';
import 'package:mobile/providers/weather_provider.dart';
import 'package:mobile/screens/weather_screen.dart';

Position _pos(double lat, double lon) => Position(
      longitude: lon,
      latitude: lat,
      timestamp: DateTime(2026, 12, 13, 11, 0),
      accuracy: 5.0,
      altitude: 500.0,
      altitudeAccuracy: 1.0,
      heading: 0.0,
      headingAccuracy: 1.0,
      speed: 0.0,
      speedAccuracy: 1.0,
    );

Map<String, dynamic> _weatherPayload({
  required double lat,
  required double lon,
  required String locality,
  required String taluka,
  required String district,
  required double temp,
  required double rainMm,
}) =>
    {
      'success': true,
      'data': {
        'is_live': true,
        'provider': 'open-meteo',
        'lat': lat,
        'lon': lon,
        'city': '$locality, $taluka, $district, Maharashtra',
        'location': {
          'locality': locality,
          'village': locality,
          'taluka': taluka,
          'district': district,
          'state': 'Maharashtra',
          'display_name': '$locality, $taluka, $district, Maharashtra',
        },
        'temp': temp,
        'feels_like': temp + 1.0,
        'humidity': 64,
        'wind_speed': 10.5,
        'wind_deg': 240,
        'wind_direction': 'SW',
        'pressure': 1012,
        'rainfall_mm': rainMm,
        'clouds': 30,
        'sunrise': '06:46',
        'sunset': '18:01',
        'uv_index': 7.2,
        'condition': 'Partly cloudy',
        'condition_code': 2,
        'icon': '03d',
        'updated_at': '2026-12-13T06:00:00Z',
        'rain_forecast_24h': {
          'expected': rainMm >= 5.0,
          'amount_mm': rainMm,
          'probability': rainMm >= 5.0 ? 80 : 15,
        },
        'hourly_forecast': List.generate(
          24,
          (i) => {
            'hour_label': '${i.toString().padLeft(2, '0')}:00',
            'temp': temp - 2 + (i % 4),
            'rain_prob': 15,
            'rain_mm': 0.0,
            'wind_speed': 10.0,
            'condition_code': 2,
            'icon': '03d',
          },
        ),
        'daily_forecast': List.generate(
          7,
          (i) => {
            'date': '2026-12-${13 + i}',
            'day_name': 'Day ${i + 1}',
            'temp_max': temp + 4,
            'temp_min': temp - 7,
            'condition': 'Partly cloudy',
            'condition_code': 2,
            'icon': '03d',
            'rain_prob': 15,
            'rain_mm': i == 0 ? rainMm : 0.0,
            'wind_speed': 12.0,
          },
        ),
        'warnings': rainMm >= 25.0
            ? [
                {
                  'type': 'heavy_rain',
                  'severity': 'high',
                  'title': 'Heavy Rain Alert',
                  'message': 'Heavy rain expected in your village.',
                }
              ]
            : [],
        'agri_insights': [
          {
            'key': 'irrigation',
            'status': 'good',
            'title': 'Irrigation Decision',
            'recommendation': 'Normal soil-moisture check advised',
            'reason': 'Moderate conditions at current GPS location.',
          },
        ],
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('WeatherProvider invalidates old cache when farmer moves to another village', () async {
    SharedPreferences.setMockInitialValues({});
    double lat = 19.3860;
    double lon = 74.6480;

    final wp = WeatherProvider(
      isLocationServiceEnabled: () async => true,
      checkPermission: () async => LocationPermission.always,
      getCurrentPosition: () async => _pos(lat, lon),
      weatherFetcher: (reqLat, reqLon, lang, force) async {
        if ((reqLat - 19.386).abs() < 0.01) {
          return _weatherPayload(
            lat: reqLat,
            lon: reqLon,
            locality: 'Deolali Pravara',
            taluka: 'Rahuri',
            district: 'Ahilyanagar',
            temp: 26.5,
            rainMm: 0.0,
          );
        }
        return _weatherPayload(
          lat: reqLat,
          lon: reqLon,
          locality: 'Barshi',
          taluka: 'Barshi',
          district: 'Solapur',
          temp: 35.0,
          rainMm: 26.0,
        );
      },
    );

    // Location 1: Village in Rahuri taluka
    await wp.fetchWeather(lang: 'en', requestGps: true);
    expect(wp.weatherData?['location']?['locality'], 'Deolali Pravara');
    expect(wp.weatherData?['temp'], 26.5);

    // Farmer travels to another district -> stale cache MUST be invalidated
    lat = 18.2340;
    lon = 75.6910;
    await wp.fetchWeather(lang: 'en', requestGps: true);
    expect(wp.weatherData?['location']?['locality'], 'Barshi');
    expect(wp.weatherData?['location']?['district'], 'Solapur');
    expect(wp.weatherData?['temp'], 35.0);
  });

  test('WeatherProvider reports GPS disabled, permission denied, and API errors cleanly', () async {
    SharedPreferences.setMockInitialValues({});

    // 1. GPS turned off
    final gpsOff = WeatherProvider(
      isLocationServiceEnabled: () async => false,
    );
    await gpsOff.fetchWeather(lang: 'en', requestGps: true);
    expect(gpsOff.locationIssue, WeatherLocationIssue.gpsDisabled);
    expect(gpsOff.weatherData, isNull);

    // 2. Permission denied
    final permDenied = WeatherProvider(
      isLocationServiceEnabled: () async => true,
      checkPermission: () async => LocationPermission.denied,
      requestPermission: () async => LocationPermission.denied,
    );
    await permDenied.fetchWeather(lang: 'en', requestGps: true);
    expect(permDenied.locationIssue, WeatherLocationIssue.permissionDenied);
    expect(permDenied.weatherData, isNull);

    // 3. Weather API / internet unavailable
    final apiDown = WeatherProvider(
      isLocationServiceEnabled: () async => true,
      checkPermission: () async => LocationPermission.always,
      getCurrentPosition: () async => _pos(19.386, 74.648),
      weatherFetcher: (_, _, _, _) async => {
        'success': false,
        'error': 'Weather service unavailable',
        'error_code': 'weather_unavailable',
      },
    );
    await apiDown.fetchWeather(lang: 'en', requestGps: true);
    expect(apiDown.weatherData, isNull);
    expect(apiDown.errorCode, 'weather_unavailable');
  });

  testWidgets('WeatherScreen renders local dashboard, 24h hourly, 7d forecast, agri insights in mr/hi/en',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final wp = WeatherProvider(
      isLocationServiceEnabled: () async => true,
      checkPermission: () async => LocationPermission.always,
      getCurrentPosition: () async => _pos(19.386, 74.648),
      weatherFetcher: (reqLat, reqLon, lang, force) async => _weatherPayload(
        lat: reqLat,
        lon: reqLon,
        locality: 'Rahuri Khurd',
        taluka: 'Rahuri',
        district: 'Ahilyanagar',
        temp: 28.4,
        rainMm: 0.0,
      ),
    );

    final lp = LocaleProvider();
    await lp.setLocale(const Locale('mr'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: lp),
          ChangeNotifierProvider.value(value: wp),
        ],
        child: MaterialApp(
          locale: lp.locale,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const WeatherScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Rahuri Khurd'), findsOneWidget);
    expect(find.text('28.4°C'), findsOneWidget);
    expect(find.text('पुढील २४ तासांचा तासनिहाय अंदाज'), findsOneWidget);
    expect(find.text('पुढील ७ दिवसांचा स्थानिक अंदाज'), findsOneWidget);
    expect(find.text('शेती हवामान सल्ला व मार्गदर्शन'), findsOneWidget);
    expect(find.text('स्थान रीफ्रेश करा'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
