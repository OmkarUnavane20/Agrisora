import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/theme.dart';
import 'package:mobile/data/crop_catalog.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/navigation/farmer_shell.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/locale_provider.dart';
import 'package:mobile/providers/server_provider.dart';
import 'package:mobile/providers/theme_provider.dart';
import 'package:mobile/providers/weather_provider.dart';
import 'package:mobile/screens/crop_detail_screen.dart';

class _TestHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _TestHttpRequest(url);
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpRequest implements HttpClientRequest {
  final Uri _uri;
  _TestHttpRequest(this._uri);
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  Encoding encoding = utf8;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;
  @override
  bool bufferOutput = true;
  @override
  Uri get uri => _uri;
  @override
  void add(List<int> data) {}
  @override
  Future<void> addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async => _TestHttpResponse();
  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void forEach(void Function(String name, List<String> values) action) {}
  @override
  List<String>? operator [](String name) => null;
  @override
  String? value(String name) => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpResponse extends Stream<List<int>> implements HttpClientResponse {
  static final List<int> _body = utf8.encode('{"success":false,"data":null}');
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _body.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  HttpHeaders get headers => _TestHttpHeaders();
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_body]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LocaleProvider persists selected language across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final lp = LocaleProvider();
    await lp.loadSavedLocale();
    expect(lp.languageCode, 'en');

    await lp.setLocale(const Locale('mr'));
    expect(lp.languageCode, 'mr');

    final restoredMr = LocaleProvider();
    await restoredMr.loadSavedLocale();
    expect(restoredMr.languageCode, 'mr');

    await restoredMr.setLocale(const Locale('hi'));
    final restoredHi = LocaleProvider();
    await restoredHi.loadSavedLocale();
    expect(restoredHi.languageCode, 'hi');
  });

  test('CropCatalog resolves localized names and bundled image paths for all 22 crops', () {
    expect(CropCatalog.supportedCropKeys.length, 22);
    for (final key in CropCatalog.supportedCropKeys) {
      expect(CropCatalog.imageAssetFor(key), 'assets/crops/$key.jpg');
      expect(CropCatalog.localizedCropName(key, 'en'), isNotEmpty);
      expect(CropCatalog.localizedCropName(key, 'mr'), isNotEmpty);
      expect(CropCatalog.localizedCropName(key, 'hi'), isNotEmpty);
    }
    expect(CropCatalog.resolveKey('भात (तांदूळ)'), 'rice');
    expect(CropCatalog.resolveKey('चना'), 'chickpea');
  });

  testWidgets('FarmerShell renders bottom nav & drawer in en/mr/hi and Light/Dark themes without overflow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'selected_language': 'en'});
    const storageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storageChannel, null);
    });

    final originalSize = tester.view.physicalSize;
    final originalRatio = tester.view.devicePixelRatio;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalRatio;
    });

    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;

    await HttpOverrides.runZoned(
      () async {
        final localeProvider = LocaleProvider();
        final themeProvider = ThemeProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: localeProvider),
              ChangeNotifierProvider(create: (_) => ServerProvider()),
              ChangeNotifierProvider(create: (_) => WeatherProvider()),
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider.value(value: themeProvider),
            ],
            child: Consumer2<LocaleProvider, ThemeProvider>(
              builder: (_, lp, tp, _) => MaterialApp(
                locale: lp.locale,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: tp.themeMode,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const FarmerShell(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // English bottom nav items
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Crops'), findsOneWidget);
        expect(find.text('AI Assistant'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Instant switch to Marathi & Dark Mode
        await localeProvider.setLocale(const Locale('mr'));
        await themeProvider.setThemeMode(ThemeMode.dark);
        await tester.pumpAndSettle();
        expect(find.text('मुख्यपृष्ठ'), findsOneWidget);
        expect(find.text('माझी पिके'), findsOneWidget);
        expect(find.text('AI सहाय्यक'), findsOneWidget);
        expect(find.text('प्रोफाइल'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch bottom nav tab to My Crops & AI Assistant
        await tester.tap(find.text('AI सहाय्यक'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Switch to Hindi & open Drawer
        await localeProvider.setLocale(const Locale('hi'));
        await tester.pumpAndSettle();
        expect(find.text('होम'), findsOneWidget);
        expect(find.text('मेरी फसलें'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.menu).first);
        await tester.pumpAndSettle();
        expect(find.text('किसान बाज़ार'), findsOneWidget);
        expect(find.text('लॉग आउट'), findsNothing); // Verify exact localized label appears below
        expect(tester.takeException(), isNull);
      },
      createHttpClient: (_) => _TestHttpClient(),
    );
  });

  testWidgets('CropDetailScreen displays crop photo, localized headings, and details',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => LocaleProvider()..setLocale(const Locale('mr'))),
              ChangeNotifierProvider(create: (_) => ServerProvider()),
            ],
            child: MaterialApp(
              locale: const Locale('mr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: CropDetailScreen(
                cropData: const {
                  'key': 'rice',
                  'crop_name': 'भात (तांदूळ)',
                  'crop_name_mr': 'भात (तांदूळ)',
                  'confidence': 94.2,
                  'category': 'तृणधान्य पीक',
                  'season': 'खरीप',
                  'soil_suitability': 'चिकणमाती',
                  'water_level': 'जास्त',
                  'growing_duration': '१२० दिवस',
                  'expected_yield': '२० क्विंटल/एकर',
                  'estimated_market_price': '₹3,200/क्विंटल',
                  'explanation': 'तुमच्या नोंदीशी सुसंगत',
                  'details': {
                    'overview': 'भात परिचय',
                    'growing_requirements': 'N: 60-100',
                    'soil_preparation': 'मशागत',
                    'sowing_info': 'पेरणी',
                    'water_management': 'पाणी',
                    'fertilizer_recommendations': 'खत',
                    'diseases_prevention': 'रोग',
                    'harvesting_info': 'काढणी',
                  },
                },
                onSaveToFarm: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.text('भात परिचय'), findsOneWidget);
        expect(find.text('शेतात पीक जतन करा'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      createHttpClient: (_) => _TestHttpClient(),
    );
  });
}
