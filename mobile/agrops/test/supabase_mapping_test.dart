import 'package:agrops/agrops_supabase.dart';
import 'package:agrops/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('newUuid menghasilkan UUID v4 yang valid dan unik', () {
    final a = newUuid();
    final b = newUuid();
    expect(isUuid(a), isTrue);
    expect(a[14], '4');
    expect(a, isNot(b));
    expect(isUuid('p1'), isFalse);
    expect(isUuid('bukan-uuid'), isFalse);
  });

  test('tanggal Indonesia <-> kolom date Postgres', () {
    expect(parseTanggalId('12 Nov 2026'), DateTime(2026, 11, 12));
    expect(parseTanggalId('2 Des 2026'), DateTime(2026, 12, 2));
    expect(parseTanggalId(''), isNull);
    expect(parseTanggalId('kemarin'), isNull);
    expect(dateOnlyIso(DateTime(2026, 11, 12)), '2026-11-12');
    expect(formatTanggalId(DateTime(2026, 12, 2)), '2 Des 2026');
  });

  test('label jadwal diturunkan dari scheduled_at', () {
    final now = DateTime(2026, 12, 22, 10); // Selasa
    expect(taskWhenLabel(DateTime(2026, 12, 22, 7), now), ('today', '07.00'));
    expect(
      taskWhenLabel(DateTime(2026, 12, 23, 8), now),
      ('upcoming', 'Besok · 08.00'),
    );
    expect(
      taskWhenLabel(DateTime(2026, 12, 24, 7), now),
      ('upcoming', 'Kamis · 07.00'),
    );
    expect(
      taskWhenLabel(DateTime(2026, 12, 21, 9), now),
      ('done', 'Kemarin · 09.00'),
    );
  });

  test('form jadwal v1 -> scheduled_at', () {
    final now = DateTime(2026, 12, 22, 10);
    expect(scheduledAtFor('today', '07.00', now), DateTime(2026, 12, 22, 7));
    expect(
      scheduledAtFor('upcoming', 'Besok · 08.00', now),
      DateTime(2026, 12, 23, 8),
    );
    expect(scheduledAtFor('today', 'ngawur', now), DateTime(2026, 12, 22, 7));
  });

  test('Plant/CareTask/GrowthLog JSON mempertahankan path storage', () {
    final p = Plant(
      id: newUuid(),
      name: 'Tomat',
      latin: 'Solanum lycopersicum',
      block: 'A',
      plantedAt: '12 Nov 2026',
      status: PlantStatus.sehat,
      photo: 'https://example.test/signed',
      qty: 3,
      notes: '',
      gallery: const ['https://example.test/signed'],
      photoPath: 'gh/plant/foto.jpg',
      galleryPaths: const ['gh/plant/foto.jpg'],
    );
    final back = Plant.fromJson(p.toJson());
    expect(back.photoPath, 'gh/plant/foto.jpg');
    expect(back.galleryPaths, ['gh/plant/foto.jpg']);

    final t = CareTask(
      id: newUuid(),
      activity: 'Penyiraman',
      plantName: 'Tomat',
      block: 'A',
      time: '07.00',
      when: 'today',
      plantId: p.id,
      scheduledAt: DateTime(2026, 12, 22, 7),
    );
    final tBack = CareTask.fromJson(t.toJson());
    expect(tBack.plantId, p.id);
    expect(tBack.scheduledAt, DateTime(2026, 12, 22, 7));

    final g = GrowthLog(
      '21 Des 2026',
      57,
      'sehat',
      'https://example.test/signed',
      id: newUuid(),
      photoPath: 'gh/plant/log.jpg',
    );
    final gBack = GrowthLog.fromJson(g.toJson());
    expect(gBack.id, g.id);
    expect(gBack.photoPath, 'gh/plant/log.jpg');
  });

  test('pesan error auth dipetakan ke Bahasa Indonesia', () {
    expect(
      authErrorId(Exception('Invalid login credentials')),
      contains('tidak cocok'),
    );
    expect(
      authErrorId(Exception('Email not confirmed')),
      contains('belum dikonfirmasi'),
    );
    expect(
      authErrorId(Exception('User already registered')),
      contains('sudah terdaftar'),
    );
    expect(
      isRlsDenied(
        Exception(
          'new row violates row-level security policy for table '
          '"greenhouse_members"',
        ),
      ),
      isTrue,
    );
  });

  test('tanpa dart-define, mode lokal (tidak terkonfigurasi)', () {
    // flutter test berjalan tanpa --dart-define-from-file.
    expect(supabaseConfigured, isFalse);
  });
}
