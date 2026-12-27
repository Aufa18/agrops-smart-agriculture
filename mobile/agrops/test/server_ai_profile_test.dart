// ignore_for_file: deprecated_member_use
import 'package:agrops/agrops_ai.dart';
import 'package:agrops/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump390(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: agroTheme(), home: home));
    await tester.pump();
  }

  testWidgets(
    'profil server AGROPS: 3 mode tanpa overflow, simpan hilang/muncul',
    (tester) async {
      AiProviderSettings? saved;
      await pump390(
        tester,
        Scaffold(
          body: ProfileScreen(
            aiSettings: const AiProviderSettings(
              mode: AiProviderMode.server,
              serverBaseUrl: 'http://192.168.1.10:8000',
              serverProvider: 'auto',
            ),
            onAiSettingsChanged: (v) => saved = v,
            accessTokenProvider: () => null,
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('Tes Koneksi'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();

      // Tiga mode tampil rapi di 390px.
      expect(find.text('Pl@ntNet'), findsWidgets);
      expect(find.text('Endpoint Kustom'), findsOneWidget);
      expect(find.text('Server AGROPS'), findsOneWidget);
      expect(find.text('Base URL server'), findsOneWidget);
      expect(find.text('http://192.168.1.10:8000'), findsWidgets);
      expect(find.text('Tes Koneksi'), findsOneWidget);
      expect(find.text('Otomatis'), findsOneWidget);
      expect(find.text('OpenAI-compatible'), findsOneWidget);
      expect(
        find.textContaining('API key provider disimpan di server'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Belum diubah: tombol simpan AI tidak ada.
      expect(find.text('Simpan Pengaturan AI'), findsNothing);

      // Ubah provider -> tombol simpan muncul, simpan -> hilang lagi.
      await tester.ensureVisible(find.text('OpenAI-compatible'));
      await tester.pump();
      await tester.tap(find.text('OpenAI-compatible'));
      await tester.pump();
      expect(find.text('Simpan Pengaturan AI'), findsOneWidget);
      await tester.ensureVisible(find.text('Simpan Pengaturan AI'));
      await tester.pump();
      await tester.tap(find.text('Simpan Pengaturan AI'));
      await tester.pump();
      expect(find.text('Simpan Pengaturan AI'), findsNothing);
      expect(saved?.mode, AiProviderMode.server);
      expect(saved?.serverBaseUrl, 'http://192.168.1.10:8000');
      expect(saved?.serverProvider, 'openai_compatible');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pindai mode server tanpa Base URL = demo berlabel jelas', (
    tester,
  ) async {
    await pump390(
      tester,
      const AiCaptureScreen(
        aiSettings: AiProviderSettings(mode: AiProviderMode.server),
      ),
    );
    expect(
      find.textContaining('Mode demo: Base URL Server AGROPS'),
      findsOneWidget,
    );
    expect(find.textContaining('Profil → Identifikasi AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pindai mode server siap: label Server AGROPS + key di server', (
    tester,
  ) async {
    await pump390(
      tester,
      const AiCaptureScreen(
        aiSettings: AiProviderSettings(
          mode: AiProviderMode.server,
          serverBaseUrl: 'http://192.168.1.10:8000',
          serverProvider: 'plantnet',
        ),
      ),
    );
    expect(
      find.textContaining('Terhubung ke Server AGROPS · Pl@ntNet'),
      findsOneWidget,
    );
    expect(
      find.textContaining('API key provider ada di server'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
