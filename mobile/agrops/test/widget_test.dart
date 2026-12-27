import 'dart:convert';

import 'package:agrops/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Agrops membuka halaman login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AgropsApp());
    await tester.pumpAndSettle();
    expect(find.text('Agrops'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);
  });

  test('Plant JSON roundtrip termasuk galeri & koordinat', () {
    final p = Plant(
      id: 'x1',
      name: 'Tomat Ceri',
      latin: 'Solanum lycopersicum',
      block: 'A',
      plantedAt: '12 Nov 2026',
      status: PlantStatus.perhatian,
      photo: 'data:image/jpeg;base64,AAAA',
      qty: 10,
      notes: 'catatan',
      lat: -6.6,
      lng: 106.8,
      gallery: ['data:image/jpeg;base64,AAAA', imgTomato],
    );
    final back = Plant.fromJson(
      jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
    );
    expect(back.name, 'Tomat Ceri');
    expect(back.status, PlantStatus.perhatian);
    expect(back.lat, -6.6);
    expect(back.gallery.length, 2);
  });

  test('CareTask & GrowthLog JSON roundtrip', () {
    final t = CareTask(
      id: 't9',
      activity: 'Pemupukan',
      plantName: 'Paprika',
      block: 'B',
      time: '08.00',
      when: 'upcoming',
      done: true,
      notif: false,
    );
    final back = CareTask.fromJson(t.toJson());
    expect(back.done, isTrue);
    expect(back.notif, isFalse);
    final g = GrowthLog.fromJson(
      const GrowthLog('1 Jan 2027', 42, 'sehat', imgSprout).toJson(),
    );
    expect(g.heightCm, 42);
  });

  test('weather_code Open-Meteo dipetakan ke Bahasa Indonesia', () {
    expect(weatherCodeLabel(0), 'Cerah');
    expect(weatherCodeLabel(2), 'Cerah berawan');
    expect(weatherCodeLabel(61), 'Hujan ringan');
    expect(weatherCodeLabel(95), 'Hujan petir');
  });

  test('parse hasil Pl@ntNet menjadi kandidat + skor', () {
    final candidates = parsePlantNetResults({
      'results': [
        {
          'score': 0.87,
          'species': {
            'scientificNameWithoutAuthor': 'Solanum lycopersicum',
            'commonNames': ['Tomat'],
          },
        },
        {
          'score': 0.12,
          'species': {
            'scientificNameWithoutAuthor': 'Capsicum annuum',
            'commonNames': <String>[],
          },
        },
      ],
    });
    expect(candidates.length, 2);
    expect(candidates.first.name, 'Tomat');
    expect(candidates.first.score, 0.87);
    expect(candidates.last.name, 'Capsicum annuum');
  });

  testWidgets(
    'dashboard tanpa koordinat: lokasi belum diatur, tanpa kota karangan',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: agroTheme(),
          home: Scaffold(
            body: DashboardScreen(
              plants: samplePlants(),
              tasks: sampleTasks(),
              greenhouseName: 'Greenhouse Melati',
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Lokasi belum diatur'), findsWidgets);
      expect(find.text('Ambil GPS'), findsOneWidget);
      expect(find.text('Isi Manual'), findsOneWidget);
      expect(find.textContaining('Greenhouse Melati'), findsWidgets);
      // Tidak ada nama kota hardcode dari versi lama.
      expect(
        find.textContaining(
          'Bog'
          'or',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'profil: nama greenhouse & lokasi dapat diatur, tanpa kota karangan',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProfileScreen(greenhouseName: 'Greenhouse Melati'),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Nama greenhouse'), findsOneWidget);
      // Tombol simpan hilang saat tersimpan; muncul bila diubah.
      expect(find.text('Simpan Nama Greenhouse'), findsNothing);
      expect(find.text('Tersimpan'), findsWidgets);
      expect(find.textContaining('Lokasi belum diatur'), findsWidgets);
      expect(find.text('Ambil GPS'), findsOneWidget);
      expect(find.text('Isi Manual'), findsOneWidget);
      expect(
        find.textContaining(
          'Bog'
          'or',
        ),
        findsNothing,
      );
    },
  );

  test('parsePlaceName dari reverse geocoding, gagal = null', () {
    expect(
      parsePlaceName({'city': 'Depok', 'principalSubdivision': 'Jawa Barat'}),
      'Depok, Jawa Barat',
    );
    expect(parsePlaceName({'locality': 'Sukamaju'}), 'Sukamaju');
    expect(parsePlaceName({}), isNull);
    expect(parsePlaceName({'city': '  '}), isNull);
  });

  test('koordinat fallback lama terdeteksi untuk migrasi', () {
    expect(isLegacyFallbackCoord(legacyFallbackLat, legacyFallbackLng), isTrue);
    expect(isLegacyFallbackCoord(-6.2, 106.8), isFalse);
    expect(isLegacyFallbackCoord(null, null), isFalse);
  });
}
