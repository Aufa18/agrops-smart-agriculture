import 'package:agrops/agrops_ai.dart';
import 'package:agrops/main.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden render 390×844 untuk state login Supabase.
/// Perbarui dengan: flutter test --update-goldens test/golden_supabase_test.dart
void main() {
  setUpAll(() async {
    // Muat font asli supaya golden terbaca (bukan blok Ahem bawaan test).
    final jakarta = FontLoader('PlusJakartaSans');
    for (final w in [400, 500, 600, 700, 800]) {
      jakarta.addFont(
        File('assets/fonts/PlusJakartaSans-$w.ttf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)),
      );
    }
    await jakarta.load();
    final icons = FontLoader('MaterialIcons');
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        '${Platform.environment['HOME']}/workspace/.tools/flutter';
    icons.addFont(
      File(
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf',
      ).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
    await icons.load();
  });

  Future<void> pump390(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: agroTheme(), home: home));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('golden: login mode Supabase', (tester) async {
    await pump390(tester, const AuthScreen(cloudMode: true));
    await expectLater(
      find.byType(AuthScreen),
      matchesGoldenFile('../screenshots/agrops_supabase_login.png'),
    );
  });

  testWidgets('golden: pengaturan AI endpoint kustom', (tester) async {
    await pump390(
      tester,
      const Scaffold(
        body: ProfileScreen(
          aiSettings: AiProviderSettings(
            mode: AiProviderMode.custom,
            baseUrl: 'https://openrouter.ai/api/v1',
            model: 'google/gemini-2.0-flash-001',
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1050));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(ProfileScreen),
      matchesGoldenFile('../screenshots/agrops_ai_provider_settings.png'),
    );
  });

  testWidgets('golden: pengaturan AI server AGROPS', (tester) async {
    await pump390(
      tester,
      const Scaffold(
        body: ProfileScreen(
          aiSettings: AiProviderSettings(
            mode: AiProviderMode.server,
            serverBaseUrl: 'http://192.168.1.10:8000',
            serverProvider: 'auto',
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1150));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(ProfileScreen),
      matchesGoldenFile('../screenshots/agrops_ai_server_settings.png'),
    );
  });
}
