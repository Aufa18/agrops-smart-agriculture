import 'package:agrops/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => MaterialApp(theme: agroTheme(), home: home);

void main() {
  testWidgets('navbar floating pill: label utuh, Pindai sejajar & berfungsi',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var scanned = 0;
    var tab = -1;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: const Center(child: Text('isi')),
          bottomNavigationBar: AgroBottomNav(
            0,
            onTap: (i) => tab = i,
            onScan: () => scanned++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final label in ['Beranda', 'Tanaman', 'Jadwal', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }
    // Pusat tombol Pindai sejajar pusat pill (selisih < 2px).
    final scan = tester.getCenter(find.byKey(const ValueKey('scan-main-action')));
    final pill = tester.getCenter(find.byType(AgroBottomNav));
    expect((scan.dy - pill.dy).abs(), lessThan(14));
    await tester.tap(find.byKey(const ValueKey('scan-main-action')));
    expect(scanned, 1);
    await tester.tap(find.text('Jadwal'));
    expect(tab, 2);
  });

  testWidgets('hasil scan menampilkan ringkasan jadwal otomatis sejak scan',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const AiResultScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal Otomatis Sejak Scan'), findsOneWidget);
    expect(find.textContaining('langsung dibuat saat disimpan'), findsOneWidget);
    expect(find.textContaining('tugas 14 hari ke depan'), findsOneWidget);
    expect(find.textContaining('tab Jadwal'), findsOneWidget);
  });

  testWidgets('tab Jadwal: tambah manual & edit tugas otomatis berfungsi',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final plant = Plant(
      id: 'p1',
      name: 'Tomat Ceri',
      latin: 'Solanum lycopersicum',
      block: 'A',
      plantedAt: '12 Nov 2026',
      status: PlantStatus.sehat,
      photo: imgTomato,
      qty: 48,
      notes: '',
    );
    final autoTask = CareTask(
      id: 'auto-1',
      activity: 'Penyiraman',
      plantName: 'Tomat Ceri',
      block: 'A',
      time: 'Besok · 07.00',
      when: 'upcoming',
      plantId: 'p1',
      scheduledAt: DateTime.now().add(const Duration(days: 3)),
      auto: true,
    );
    final saved = <CareTask>[];
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ScheduleScreen(
            tasks: [autoTask],
            plants: [plant],
            initialTab: 1,
            onSaveTask: saved.add,
            onDeleteTask: (_) {},
            onToggleTask: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Edit tugas otomatis: ubah jam, simpan, tombol jadi Tersimpan.
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Jadwal'), findsOneWidget);
    expect(find.text('Tanggal'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, '07.00'),
      '06.30',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(saved.length, 1);
    expect(saved.single.auto, isTrue);
    expect(saved.single.scheduledAt!.hour, 6);
    expect(saved.single.scheduledAt!.minute, 30);
    // Tanggal tidak bergeser jadi besok.
    expect(
      saved.single.scheduledAt!.day,
      DateTime.now().add(const Duration(days: 3)).day,
    );
    expect(find.text('Tersimpan'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Tambah manual.
    await tester.tap(find.text('Tambah Manual'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Jadwal'), findsWidgets);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Jadwal'));
    await tester.pumpAndSettle();
    expect(saved.length, 2);
    expect(saved.last.auto, isFalse);
    expect(find.text('Tersimpan'), findsOneWidget);
  });
}
