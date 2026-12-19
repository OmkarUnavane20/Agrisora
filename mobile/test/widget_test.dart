import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/theme.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/main.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/locale_provider.dart';
import 'package:mobile/providers/server_provider.dart';
import 'package:mobile/providers/theme_provider.dart';
import 'package:mobile/providers/weather_provider.dart';
import 'package:mobile/screens/admin/admin_dashboard.dart';
import 'package:mobile/screens/auth/farmer_login_screen.dart';
import 'package:mobile/screens/auth/welcome_screen.dart';
import 'package:mobile/screens/crop_screen.dart';
import 'package:mobile/screens/expenses_screen.dart';
import 'package:mobile/screens/home_screen.dart';
import 'package:mobile/screens/marketplace_screen.dart';
import 'package:mobile/screens/price_screen.dart';
import 'package:mobile/screens/settings_screen.dart';

class _FakeHttpClient implements HttpClient {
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
      _FakeHttpClientRequest(url);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final Uri _uri;
  _FakeHttpClientRequest(this._uri);

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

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
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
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

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final List<int> _body = utf8.encode('{"success": true, "data": [], "error": null}');

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _body.length;

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_body).listen(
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

  testWidgets('Agrisora loads and renders splash and language choices', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => ServerProvider()),
          ChangeNotifierProvider(create: (_) => WeatherProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const SmartAgriApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title and Language buttons render
    expect(find.text('Agrisora'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('मराठी'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
  });

  test('ThemeProvider persists Light, Dark, and System theme modes', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider();
    await provider.loadSavedTheme();
    expect(provider.themeMode, ThemeMode.system);

    await provider.setThemeMode(ThemeMode.dark);
    expect(provider.themeMode, ThemeMode.dark);

    // Simulate app restart
    final restored = ThemeProvider();
    await restored.loadSavedTheme();
    expect(restored.themeMode, ThemeMode.dark);

    await restored.setThemeMode(ThemeMode.light);
    final restoredLight = ThemeProvider();
    await restoredLight.loadSavedTheme();
    expect(restoredLight.themeMode, ThemeMode.light);
  });

  testWidgets('Dialog TextEditingControllers survive dialog pop transition cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    const storageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storageChannel, null);
    });

    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => LocaleProvider()),
              ChangeNotifierProvider(create: (_) => WeatherProvider()),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: CropScreen(initialTab: 1),
            ),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Crop'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'Wheat');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ExpensesScreen(),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Expense'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'Urea');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
      createHttpClient: (_) => _FakeHttpClient(),
    );
  });

  test('Dark Mode uses Midnight Navy + Fresh Emerald palette and keeps Light Mode intact', () {
    expect(AgroColors.light.primary, const Color(0xFF4CAF50));
    expect(AgroColors.light.background, const Color(0xFFF8FAF7));
    expect(AgroColors.light.surface, const Color(0xFFFFFFFF));

    expect(AgroColors.dark.background, const Color(0xFF111827));
    expect(AgroColors.dark.secondaryBackground, const Color(0xFF151F30));
    expect(AgroColors.dark.surface, const Color(0xFF1E293B));
    expect(AgroColors.dark.elevatedCard, const Color(0xFF263449));
    expect(AgroColors.dark.selectedSurface, const Color(0xFF263B50));
    expect(AgroColors.dark.primary, const Color(0xFF4ADE80));
    expect(AgroColors.dark.secondary, const Color(0xFF2DD4BF));
    expect(AgroColors.dark.softEmerald, const Color(0xFF86EFAC));
    expect(AgroColors.dark.lightAccent, const Color(0xFFA7F3D0));
    expect(AgroColors.dark.primaryText, const Color(0xFFF8FAFC));
    expect(AgroColors.dark.secondaryText, const Color(0xFFCBD5E1));
    expect(AgroColors.dark.mutedText, const Color(0xFF94A3B8));
    expect(AgroColors.dark.disabledText, const Color(0xFF64748B));
    expect(AgroColors.dark.border, const Color(0xFF334155));
    expect(AgroColors.dark.divider, const Color(0xFF29364A));
    expect(AgroColors.dark.success, const Color(0xFF4ADE80));
    expect(AgroColors.dark.warningText, const Color(0xFFFBBF24));
    expect(AgroColors.dark.errorText, const Color(0xFFFB7185));
    expect(AgroColors.dark.info, const Color(0xFF38BDF8));
    expect(AppTheme.darkTheme.scaffoldBackgroundColor, const Color(0xFF111827));
  });

  testWidgets('Dark Mode screens render cleanly with Midnight Navy palette',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    const storageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storageChannel, null);
    });

    await HttpOverrides.runZoned(
      () async {
        Future<void> pumpDarkScreen(Widget child) async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => LocaleProvider()),
                ChangeNotifierProvider(create: (_) => ServerProvider()),
                ChangeNotifierProvider(create: (_) => WeatherProvider()),
                ChangeNotifierProvider(create: (_) => AuthProvider()),
                ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: ThemeMode.dark,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: child,
              ),
            ),
          );
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 30));
          });
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await pumpDarkScreen(const WelcomeScreen());
        expect(find.text('Agrisora'), findsOneWidget);
        expect(find.text('Continue with Email OTP'), findsOneWidget);

        await pumpDarkScreen(const FarmerLoginScreen());
        expect(find.text('Sign In with Email OTP'), findsOneWidget);

        await pumpDarkScreen(const HomeScreen());
        await pumpDarkScreen(const PriceScreen());
        await pumpDarkScreen(const MarketplaceScreen());
        await pumpDarkScreen(const SettingsScreen());
        await pumpDarkScreen(const AdminDashboard());
      },
      createHttpClient: (_) => _FakeHttpClient(),
    );
  });
}
