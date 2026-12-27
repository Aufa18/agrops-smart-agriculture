import 'package:agrops/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Plant _plant(String name, {PlantStatus status = PlantStatus.sehat}) => Plant(
  id: 'px',
  name: name,
  latin: '',
  block: 'A',
  plantedAt: '1 Des 2026',
  status: status,
  photo: imgTomato,
  qty: 10,
  notes: '',
);

void main() {
  final from = DateTime(2026, 12, 22, 6); // sebelum jam siram 07.00
  var seq = 0;
  String ids() => 'auto-${seq++}';

  group('generator jadwal otomatis', () {
    test('kategori dari nama tanaman', () {
      expect(plantCategoryOf('Tomat Ceri'), PlantCategory.buah);
      expect(plantCategoryOf('Cabai Rawit'), PlantCategory.buah);
      expect(plantCategoryOf('Selada Hidroponik'), PlantCategory.daun);
      expect(plantCategoryOf('Pakcoy'), PlantCategory.daun);
      expect(plantCategoryOf('Stroberi'), PlantCategory.stroberi);
      expect(plantCategoryOf('Mentimun'), PlantCategory.mentimun);
      expect(plantCategoryOf('Anggrek'), PlantCategory.umum);
    });

    test('buah: siram harian, pupuk 2x, cek tiap 3 hari, 14 hari', () {
      final plan = generateAutoTasks(
        plantId: 'px',
        plantName: 'Tomat Ceri',
        block: 'A',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 11, 12),
        from: from,
        idFactory: ids,
      );
      int count(String a) => plan.where((t) => t.activity == a).length;
      expect(count('Penyiraman'), 14);
      expect(count('Pemupukan'), 2);
      expect(count('Pengecekan'), 5); // hari 0,3,6,9,12
      expect(plan.every((t) => t.auto), isTrue);
      expect(plan.every((t) => t.plantId == 'px'), isTrue);
      expect(
        plan
            .where((t) => t.activity == 'Penyiraman')
            .every((t) => t.scheduledAt!.hour == 7),
        isTrue,
      );
    });

    test('perlu perhatian: pengecekan tiap hari', () {
      final plan = generateAutoTasks(
        plantId: 'px',
        plantName: 'Cabai Rawit',
        block: 'C',
        status: PlantStatus.perhatian,
        plantedAt: DateTime(2026, 11, 5),
        from: from,
        idFactory: ids,
      );
      expect(plan.where((t) => t.activity == 'Pengecekan').length, 14);
    });

    test('umum tua: siram selang-seling; muda: tiap hari', () {
      final tua = generateAutoTasks(
        plantId: 'px',
        plantName: 'Anggrek',
        block: 'A',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 10, 1),
        from: from,
        idFactory: ids,
      );
      expect(tua.where((t) => t.activity == 'Penyiraman').length, 7);
      final muda = generateAutoTasks(
        plantId: 'px',
        plantName: 'Anggrek',
        block: 'A',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 12, 20),
        from: from,
        idFactory: ids,
      );
      expect(muda.where((t) => t.activity == 'Penyiraman').length, 14);
    });

    test('anti-duplikat: jalan dua kali tidak menggandakan', () {
      final first = generateAutoTasks(
        plantId: 'px',
        plantName: 'Selada Hidroponik',
        block: 'B',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 11, 28),
        from: from,
        idFactory: ids,
      );
      final second = generateAutoTasks(
        plantId: 'px',
        plantName: 'Selada Hidroponik',
        block: 'B',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 11, 28),
        from: from,
        existing: first,
        idFactory: ids,
      );
      expect(second, isEmpty);
      expect(autoScheduleSummary(second), contains('Tidak ada tugas baru'));
    });

    test('tugas yang waktunya sudah lewat hari ini tidak dibuat', () {
      final plan = generateAutoTasks(
        plantId: 'px',
        plantName: 'Tomat Ceri',
        block: 'A',
        status: PlantStatus.sehat,
        plantedAt: DateTime(2026, 11, 12),
        from: DateTime(2026, 12, 22, 8), // siram 07.00 sudah lewat
        idFactory: ids,
      );
      expect(
        plan.any((t) => t.activity == 'Penyiraman' && t.scheduledAt!.day == 22),
        isFalse,
      );
    });
  });

  testWidgets('navbar: Pindai di tengah membuka aksi scan', (tester) async {
    var scanned = false;
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: agroTheme(),
        home: withNav(
          const Center(child: Text('isi')),
          0,
          onScan: () => scanned = true,
          onTap: (i) => tapped = i,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('scan-main-action')), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.document_scanner_outlined));
    expect(scanned, isTrue);
    await tester.tap(find.text('Jadwal'));
    expect(tapped, 2);
  });

  testWidgets(
    'profil: tombol simpan hilang saat tersimpan, muncul saat diubah',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: agroTheme(),
          home: const Scaffold(
            body: ProfileScreen(greenhouseName: 'Greenhouse Melati'),
          ),
        ),
      );
      await tester.pump();
      // Belum ada perubahan: tidak ada tombol Simpan Nama Greenhouse.
      expect(find.text('Simpan Nama Greenhouse'), findsNothing);
      expect(find.text('Tersimpan'), findsWidgets);
      await tester.enterText(
        find.widgetWithText(TextField, 'Greenhouse Melati'),
        'Greenhouse Melati Baru',
      );
      await tester.pump();
      expect(find.text('Simpan Nama Greenhouse'), findsOneWidget);
      await tester.tap(find.text('Simpan Nama Greenhouse'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan Nama Greenhouse'), findsNothing);
    },
  );

  testWidgets('ikon edit detail tanaman membuka form edit', (tester) async {
    Plant? edited;
    await tester.pumpWidget(
      MaterialApp(
        theme: agroTheme(),
        home: Builder(
          builder: (context) => PlantDetailScreen(
            plant: _plant('Tomat Ceri'),
            tasks: const [],
            growthLogs: const [],
            onEdit: () async {
              edited = await Navigator.push<Plant>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PlantFormScreen(initial: _plant('Tomat Ceri')),
                ),
              );
              return edited;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Tanaman'), findsOneWidget);
    // Belum diubah: tombol simpan tidak ada, indikator tersimpan ada.
    expect(find.text('Simpan Perubahan'), findsNothing);
    expect(find.text('Tersimpan'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tomat Ceri'),
      'Tomat Ceri Unggul',
    );
    await tester.pump();
    expect(find.text('Simpan Perubahan'), findsOneWidget);
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    // Setelah simpan tombol hilang lagi.
    expect(find.text('Simpan Perubahan'), findsNothing);
    expect(find.text('Tersimpan'), findsOneWidget);
  });

  testWidgets('ikon edit daftar tanaman & jadwal berfungsi', (tester) async {
    Plant? editPlant;
    CareTask? savedTask;
    // Tanggal relatif hari ini: label edit jadwal dihitung dari
    // DateTime.now(), tanggal tetap akan basi dan menggagalkan test.
    final today = DateTime.now();
    final task = CareTask(
      id: 't1',
      activity: 'Penyiraman',
      plantName: 'Tomat Ceri',
      block: 'A',
      time: '07.00',
      when: 'today',
      plantId: 'px',
      scheduledAt: DateTime(today.year, today.month, today.day, 7),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: agroTheme(),
        home: Scaffold(
          body: PlantListScreen(
            plants: [_plant('Tomat Ceri')],
            tasks: [task],
            onEditPlant: (p) => editPlant = p,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Edit tanaman Tomat Ceri'));
    expect(editPlant?.name, 'Tomat Ceri');

    await tester.pumpWidget(
      MaterialApp(
        theme: agroTheme(),
        home: Scaffold(
          body: ScheduleScreen(
            tasks: [task],
            plants: [_plant('Tomat Ceri')],
            onSaveTask: (t) => savedTask = t,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Jadwal'), findsOneWidget);
    // Belum diubah: tombol Simpan tidak tampil.
    expect(find.widgetWithText(ElevatedButton, 'Simpan'), findsNothing);
    expect(find.text('Tersimpan'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '07.00'), '08.30');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(savedTask?.time, '08.30');
    expect(find.widgetWithText(ElevatedButton, 'Simpan'), findsNothing);
    expect(find.text('Tersimpan'), findsOneWidget);
  });

  testWidgets('ikon edit profil membuka dialog edit nama', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: agroTheme(),
        home: const Scaffold(body: ProfileScreen(userName: 'Ayyasy')),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Edit nama pengguna'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Nama Pengguna'), findsOneWidget);
    expect(find.text('Tersimpan'), findsWidgets);
  });

  testWidgets('form tanaman baru: toggle jadwal otomatis + ringkasan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: agroTheme(), home: const PlantFormScreen()),
    );
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, ''), 'Tomat Ceri');
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Buat jadwal otomatis'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Buat jadwal otomatis'), findsOneWidget);
    expect(find.textContaining('tugas 14 hari ke depan'), findsOneWidget);
  });
}
