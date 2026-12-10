import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/weather_provider.dart';
import 'package:mobile/screens/crop_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('climate card header fits common mobile widths and locales', (tester) async {
    final originalSize = tester.view.physicalSize;
    final originalRatio = tester.view.devicePixelRatio;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalRatio;
    });

    for (final width in [320.0, 360.0, 400.0, 600.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;

      for (final locale in const [Locale('en'), Locale('hi'), Locale('mr')]) {
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => WeatherProvider(),
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const CropScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'width=$width locale=${locale.languageCode}');
      }
    }
  });

  testWidgets('all supported crop thumbnails are bundled and render', (tester) async {
    const cropKeys = [
      'apple', 'banana', 'blackgram', 'chickpea', 'coconut', 'coffee', 'cotton',
      'grapes', 'jute', 'kidneybeans', 'lentil', 'maize', 'mango', 'mothbeans',
      'mungbean', 'muskmelon', 'orange', 'papaya', 'pigeonpeas', 'pomegranate',
      'rice', 'watermelon',
    ];

    for (final crop in cropKeys) {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 48,
            height: 48,
            child: Image.asset('assets/crops/$crop.jpg', fit: BoxFit.cover),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'crop=$crop');
      expect(find.byType(Image), findsOneWidget, reason: 'crop=$crop');
    }
  });
}
