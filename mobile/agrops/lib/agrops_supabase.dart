// AGROPS — konfigurasi & pemetaan data Supabase.
//
// File ini sengaja hanya berisi konstanta build dan fungsi murni
// (pemetaan model <-> baris tabel, tanggal, pesan error) supaya bisa
// diuji unit tanpa jaringan. Panggilan Supabase-nya sendiri ada di
// root state lib/main.dart.
//
// Konfigurasi datang dari --dart-define-from-file=config/dev.json:
//   SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY
// Tanpa keduanya aplikasi berjalan dalam mode lokal/demo seperti v1 final.

import 'dart:math';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

/// True bila build diberi URL + publishable key Supabase.
bool get supabaseConfigured =>
    supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

/// Redirect setelah klik link konfirmasi email (terdaftar di Auth config).
const authRedirectUrl = 'id.agrops.agrops://login-callback/';

/// Bucket foto privat; path: `greenhouse_id/plant_id/nama-file`.
const photoBucket = 'plant-photos';

final _rng = Random.secure();

/// UUID v4 dari Random.secure — dipakai sebagai id baris yang dibuat
/// klien, supaya insert tidak perlu membaca balik barisnya (penting
/// untuk greenhouse: policy select hanya untuk anggota, dan pembuat
/// belum jadi anggota sebelum baris member-nya masuk).
String newUuid() {
  final b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String hex(int start, int end) =>
      b.sublist(start, end).map((e) => e.toRadixString(16).padLeft(2, '0')).join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

bool isUuid(String s) => RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
).hasMatch(s.trim());

const _monthsId = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String formatTanggalId(DateTime d) =>
    '${d.day} ${_monthsId[d.month - 1]} ${d.year}';

/// '12 Nov 2026' -> DateTime(2026, 11, 12); null bila tidak terbaca.
DateTime? parseTanggalId(String s) {
  final parts = s.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = _monthsId.indexOf(parts[1]) + 1;
  final year = int.tryParse(parts[2]);
  if (day == null || month == 0 || year == null) return null;
  return DateTime(year, month, day);
}

/// DateTime -> '2026-11-12' untuk kolom date Postgres.
String dateOnlyIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Label waktu jadwal dari scheduled_at: ('today'|'upcoming'|'done', label).
/// Label mengikuti gaya v1: '07.00', 'Besok · 08.00', 'Kamis · 07.00',
/// 'Kemarin · 09.00'.
(String, String) taskWhenLabel(DateTime scheduled, DateTime now) {
  final hh = scheduled.hour.toString().padLeft(2, '0');
  final mm = scheduled.minute.toString().padLeft(2, '0');
  final clock = '$hh.$mm';
  final day = DateTime(scheduled.year, scheduled.month, scheduled.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return ('today', clock);
  if (diff == 1) return ('upcoming', 'Besok · $clock');
  if (diff == -1) return ('done', 'Kemarin · $clock');
  if (diff > 1) {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return ('upcoming', '${days[scheduled.weekday - 1]} · $clock');
  }
  return ('done', '${formatTanggalId(scheduled)} · $clock');
}

/// Kebalikannya untuk form jadwal v1: when 'today'|'upcoming' + teks
/// waktu '07.00'/'07:00' -> DateTime lokal (upcoming = besok).
DateTime scheduledAtFor(String when, String timeText, DateTime now) {
  final m = RegExp(r'(\d{1,2})[.:](\d{2})').firstMatch(timeText);
  final hour = m == null ? 7 : int.parse(m.group(1)!).clamp(0, 23);
  final minute = m == null ? 0 : int.parse(m.group(2)!).clamp(0, 59);
  final base = DateTime(now.year, now.month, now.day, hour, minute);
  return when == 'upcoming' ? base.add(const Duration(days: 1)) : base;
}

/// Pesan error Auth Supabase -> Bahasa Indonesia yang jujur.
String authErrorId(Object error) {
  final msg = error.toString().toLowerCase();
  if (msg.contains('invalid login credentials')) {
    return 'Email atau password tidak cocok. Periksa kembali, atau daftar bila belum punya akun.';
  }
  if (msg.contains('email not confirmed')) {
    return 'Email belum dikonfirmasi. Buka kotak masukmu dan klik link konfirmasi dari Supabase, lalu masuk lagi.';
  }
  if (msg.contains('user already registered') ||
      msg.contains('already been registered')) {
    return 'Email ini sudah terdaftar. Silakan masuk, atau gunakan email lain.';
  }
  if (msg.contains('password') &&
      (msg.contains('at least') || msg.contains('weak') || msg.contains('short'))) {
    return 'Password terlalu pendek/lemah. Gunakan minimal 8 karakter.';
  }
  if (msg.contains('rate limit') || msg.contains('too many')) {
    return 'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.';
  }
  if (msg.contains('socket') ||
      msg.contains('network') ||
      msg.contains('failed host lookup') ||
      msg.contains('clientexception')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
  }
  return 'Autentikasi gagal: $error';
}

/// True bila error PostgREST/RLS karena policy menolak (mis. gabung
/// greenhouse yang bukan milikmu).
bool isRlsDenied(Object error) {
  final msg = error.toString().toLowerCase();
  return msg.contains('row-level security') || msg.contains('42501');
}
