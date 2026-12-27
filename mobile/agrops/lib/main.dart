import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'agrops_ai.dart';
import 'agrops_supabase.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AGROPS — Smart Agriculture & Greenhouse Operations Management
// Material 3 · 390×844 · Plus Jakarta Sans · Bahasa Indonesia
// Satu sumber data (plants/tasks) di root → Dashboard, Daftar, Detail,
// Jadwal, Riwayat selalu sinkron. Mode board (?board=1) me-render 10
// artboard sekaligus untuk mockup dari render asli Flutter.
// ─────────────────────────────────────────────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseConfigured) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
  }
  runApp(const AgropsApp());
}

/// Klien Supabase; hanya boleh dipanggil bila [supabaseConfigured].
SupabaseClient get supa => Supabase.instance.client;

/// Access token sesi Supabase saat ini (untuk Bearer ke Server AGROPS),
/// atau null bila Supabase tidak dikonfigurasi / belum login. Token
/// tidak pernah disimpan di pengaturan AI.
String? currentSupabaseAccessToken() {
  if (!supabaseConfigured) return null;
  try {
    return supa.auth.currentSession?.accessToken;
  } catch (_) {
    return null;
  }
}

// ── Design tokens (M01) ──────────────────────────────────────────────────────
class AgroColors {
  static const primary = Color(0xFF1B6B46);
  static const primaryDark = Color(0xFF124D31);
  static const primaryContainer = Color(0xFFE6F4EC);
  static const secondary = Color(0xFF2F9E66);
  static const ai = Color(0xFF0E9F9F);
  static const aiDark = Color(0xFF0B7C7C);
  static const aiContainer = Color(0xFFE0F5F5);
  static const background = Color(0xFFF5F7F6);
  static const card = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF121F18);
  static const textSecondary = Color(0xFF52665B);
  static const warning = Color(0xFFD97706);
  static const warningContainer = Color(0xFFFEF3E2);
  static const error = Color(0xFFDC2626);
  static const border = Color(0xFFE2EAE5);
}

const imgTomato = 'assets/images/tomato.jpg';
const imgLettuce = 'assets/images/lettuce.jpg';
const imgChili = 'assets/images/chili.jpg';
const imgPaprika = 'assets/images/paprika.jpg';
const imgSpinach = 'assets/images/spinach.jpg';
const imgStrawberry = 'assets/images/strawberry.jpg';
const imgGreenhouse = 'assets/images/greenhouse.jpg';
const imgLeaf = 'assets/images/leaf.jpg';
const imgSeedling = 'assets/images/seedling.jpg';
const imgSprout = 'assets/images/sprout.jpg';
const imgHands = 'assets/images/hands.jpg';
const imgRows = 'assets/images/rows.jpg';

// ── Models ───────────────────────────────────────────────────────────────────
enum PlantStatus { sehat, perhatian }

extension PlantStatusX on PlantStatus {
  String get label => this == PlantStatus.sehat ? 'Sehat' : 'Perlu Perhatian';
}

class Plant {
  Plant({
    required this.id,
    required this.name,
    required this.latin,
    required this.block,
    required this.plantedAt,
    required this.status,
    required this.photo,
    required this.qty,
    required this.notes,
    this.lat,
    this.lng,
    List<String>? gallery,
    this.photoPath,
    List<String>? galleryPaths,
    this.autoSchedule = true,
  }) : gallery = gallery ?? [photo],
       galleryPaths = galleryPaths ?? const [];
  final String id;
  String name, latin, block, plantedAt, photo, notes;
  PlantStatus status;
  int qty;

  /// Koordinat tanaman; null bila belum pernah diambil dari GPS.
  double? lat, lng;

  /// Dokumentasi foto untuk ditampilkan: path asset, data-URI base64
  /// (mode lokal), atau signed URL (mode Supabase).
  List<String> gallery;

  /// Path foto utama di bucket plant-photos (mode Supabase), bila ada.
  String? photoPath;

  /// Path storage sejajar dengan [gallery] ('' untuk asset/data-URI).
  List<String> galleryPaths;

  /// Pilihan form: buat jadwal perawatan otomatis saat tanaman baru
  /// disimpan. Transient (tidak dikirim ke Supabase).
  bool autoSchedule;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latin': latin,
    'block': block,
    'plantedAt': plantedAt,
    'status': status.name,
    'photo': photo,
    'qty': qty,
    'notes': notes,
    'lat': lat,
    'lng': lng,
    'gallery': gallery,
    'photoPath': photoPath,
    'galleryPaths': galleryPaths,
    'autoSchedule': autoSchedule,
  };

  factory Plant.fromJson(Map<String, dynamic> j) => Plant(
    id: j['id'] as String,
    name: j['name'] as String,
    latin: (j['latin'] as String?) ?? '',
    block: j['block'] as String,
    plantedAt: (j['plantedAt'] as String?) ?? '',
    status: PlantStatus.values.firstWhere(
      (e) => e.name == j['status'],
      orElse: () => PlantStatus.sehat,
    ),
    photo: (j['photo'] as String?) ?? imgSeedling,
    qty: (j['qty'] as num?)?.toInt() ?? 1,
    notes: (j['notes'] as String?) ?? '',
    lat: (j['lat'] as num?)?.toDouble(),
    lng: (j['lng'] as num?)?.toDouble(),
    gallery: ((j['gallery'] as List?) ?? const []).cast<String>(),
    photoPath: j['photoPath'] as String?,
    galleryPaths: ((j['galleryPaths'] as List?) ?? const []).cast<String>(),
    autoSchedule: (j['autoSchedule'] as bool?) ?? true,
  );
}

class CareTask {
  CareTask({
    required this.id,
    required this.activity,
    required this.plantName,
    required this.block,
    required this.time,
    required this.when, // 'today' | 'upcoming'
    this.done = false,
    this.notif = true,
    this.plantId,
    this.scheduledAt,
    this.auto = false,
  });
  final String id;
  String activity, plantName, block, time, when;
  bool done, notif;

  /// Id tanaman di Supabase (mode cloud); null di mode lokal.
  String? plantId;

  /// Waktu terjadwal sungguhan (mode cloud); label [time]/[when]
  /// diturunkan darinya.
  DateTime? scheduledAt;

  /// Dibuat generator jadwal otomatis. Kolom Supabase tidak punya
  /// penanda ini, jadi hanya tersimpan lokal/cache.
  bool auto;

  Map<String, dynamic> toJson() => {
    'id': id,
    'activity': activity,
    'plantName': plantName,
    'block': block,
    'time': time,
    'when': when,
    'done': done,
    'notif': notif,
    'plantId': plantId,
    'scheduledAt': scheduledAt?.toIso8601String(),
    'auto': auto,
  };

  factory CareTask.fromJson(Map<String, dynamic> j) => CareTask(
    id: j['id'] as String,
    activity: j['activity'] as String,
    plantName: j['plantName'] as String,
    block: j['block'] as String,
    time: j['time'] as String,
    when: j['when'] as String,
    done: (j['done'] as bool?) ?? false,
    notif: (j['notif'] as bool?) ?? true,
    plantId: j['plantId'] as String?,
    scheduledAt: DateTime.tryParse((j['scheduledAt'] as String?) ?? ''),
    auto: (j['auto'] as bool?) ?? false,
  );
  IconData get icon => switch (activity) {
    'Penyiraman' => Icons.water_drop_outlined,
    'Pemupukan' => Icons.eco_outlined,
    _ => Icons.search_outlined,
  };
  Color get color => switch (activity) {
    'Penyiraman' => const Color(0xFF0284C7),
    'Pemupukan' => AgroColors.secondary,
    _ => AgroColors.warning,
  };
}

class GrowthLog {
  const GrowthLog(
    this.date,
    this.heightCm,
    this.note,
    this.photo, {
    this.id = '',
    this.photoPath,
  });
  final String date, note, photo;
  final double heightCm;

  /// Id baris growth_logs di Supabase (mode cloud).
  final String id;

  /// Path foto di bucket plant-photos (mode cloud), bila ada.
  final String? photoPath;

  Map<String, dynamic> toJson() => {
    'date': date,
    'heightCm': heightCm,
    'note': note,
    'photo': photo,
    'id': id,
    'photoPath': photoPath,
  };

  factory GrowthLog.fromJson(Map<String, dynamic> j) => GrowthLog(
    j['date'] as String,
    (j['heightCm'] as num).toDouble(),
    (j['note'] as String?) ?? '',
    (j['photo'] as String?) ?? imgSprout,
    id: (j['id'] as String?) ?? '',
    photoPath: j['photoPath'] as String?,
  );
}

// ── Jadwal perawatan otomatis ────────────────────────────────────────────────
enum PlantCategory { buah, daun, stroberi, mentimun, umum }

extension PlantCategoryX on PlantCategory {
  String get label => switch (this) {
    PlantCategory.buah => 'Tanaman buah',
    PlantCategory.daun => 'Sayuran daun',
    PlantCategory.stroberi => 'Stroberi',
    PlantCategory.mentimun => 'Mentimun',
    PlantCategory.umum => 'Umum',
  };
}

/// Kategori perawatan dari nama umum/latin tanaman.
PlantCategory plantCategoryOf(String name, [String latin = '']) {
  final n = '${name.toLowerCase()} ${latin.toLowerCase()}';
  bool has(List<String> keys) => keys.any(n.contains);
  if (has(['stroberi', 'strawberry', 'fragaria'])) {
    return PlantCategory.stroberi;
  }
  if (has(['mentimun', 'timun', 'cucumis'])) return PlantCategory.mentimun;
  if (has([
    'tomat',
    'cabai',
    'cabe',
    'paprika',
    'terong',
    'solanum lycopersicum',
    'capsicum',
    'solanum melongena',
  ])) {
    return PlantCategory.buah;
  }
  if (has([
    'selada',
    'bayam',
    'pakcoy',
    'pak choy',
    'kangkung',
    'sawi',
    'lactuca',
    'amaranthus',
    'brassica',
    'ipomoea',
  ])) {
    return PlantCategory.daun;
  }
  return PlantCategory.umum;
}

/// Kunci anti-duplikat: tanaman + aktivitas + tanggal + jam.
String careTaskKey({
  String? plantId,
  required String plantName,
  required String block,
  required String activity,
  required DateTime scheduledAt,
}) =>
    '${plantId ?? '$plantName|$block'}|$activity|'
    '${scheduledAt.year}-${scheduledAt.month}-${scheduledAt.day}|'
    '${scheduledAt.hour}:${scheduledAt.minute}';

/// Generator murni jadwal otomatis [days] hari ke depan.
///
/// Aturan (jam pagi greenhouse):
/// - Buah (tomat/cabai/paprika/terong): siram tiap hari 07.00,
///   pupuk hari ke-3 & ke-10 pukul 08.00, cek tiap 3 hari 09.30.
/// - Daun (selada/bayam/pakcoy/kangkung): siram tiap hari 07.00,
///   pupuk hari ke-4 & ke-11, cek tiap 2 hari (EC/pH & daun).
/// - Stroberi: siram tiap hari 07.00 (media lembap, hindari basah
///   berlebih), pupuk mingguan, cek tiap 2 hari (buah busuk).
/// - Mentimun: siram tiap hari 07.00 + sore 16.00 selang-seling,
///   pupuk hari ke-3 & ke-10, cek tiap 3 hari.
/// - Umum: siram tiap 2 hari, pupuk mingguan, cek tiap 3 hari.
/// - Tanaman muda (< 14 hari): penyiraman jadi tiap hari.
/// - Status Perlu Perhatian: pengecekan tiap hari 09.30.
/// Tugas yang waktunya sudah lewat hari ini dan yang duplikat dengan
/// [existing] tidak dibuat.
List<CareTask> generateAutoTasks({
  required String plantId,
  required String plantName,
  String latin = '',
  required String block,
  required PlantStatus status,
  DateTime? plantedAt,
  required DateTime from,
  int days = 14,
  List<CareTask> existing = const [],
  required String Function() idFactory,
}) {
  final category = plantCategoryOf(plantName, latin);
  final ageDays = plantedAt == null
      ? 30
      : DateTime(from.year, from.month, from.day)
            .difference(
              DateTime(plantedAt.year, plantedAt.month, plantedAt.day),
            )
            .inDays;
  final young = ageDays >= 0 && ageDays < 14;
  final taken = <String>{
    for (final t in existing)
      if (t.scheduledAt != null)
        careTaskKey(
          plantId: t.plantId,
          plantName: t.plantName,
          block: t.block,
          activity: t.activity,
          scheduledAt: t.scheduledAt!,
        ),
  };
  final result = <CareTask>[];
  void add(String activity, int dayOffset, int hour, int minute) {
    final at = DateTime(
      from.year,
      from.month,
      from.day + dayOffset,
      hour,
      minute,
    );
    if (!at.isAfter(from)) return;
    final key = careTaskKey(
      plantId: plantId,
      plantName: plantName,
      block: block,
      activity: activity,
      scheduledAt: at,
    );
    // Tugas lama tanpa plantId (mode lokal lama) dicocokkan nama+blok.
    final legacyKey = careTaskKey(
      plantName: plantName,
      block: block,
      activity: activity,
      scheduledAt: at,
    );
    if (taken.contains(key) || taken.contains(legacyKey)) return;
    taken.add(key);
    final (whenKey, label) = taskWhenLabel(at, from);
    result.add(
      CareTask(
        id: idFactory(),
        activity: activity,
        plantName: plantName,
        block: block,
        time: label,
        when: whenKey,
        plantId: plantId,
        scheduledAt: at,
        auto: true,
      ),
    );
  }

  for (var d = 0; d < days; d++) {
    final waterDaily = young || category != PlantCategory.umum;
    if (waterDaily || d.isEven) add('Penyiraman', d, 7, 0);
    if (category == PlantCategory.mentimun && d.isOdd) {
      add('Penyiraman', d, 16, 0);
    }
    final fertilizeDays = switch (category) {
      PlantCategory.buah || PlantCategory.mentimun => const [2, 9],
      PlantCategory.daun => const [3, 10],
      PlantCategory.stroberi || PlantCategory.umum => const [6, 13],
    };
    if (fertilizeDays.contains(d)) add('Pemupukan', d, 8, 0);
    final checkEvery = status == PlantStatus.perhatian
        ? 1
        : switch (category) {
            PlantCategory.daun || PlantCategory.stroberi => 2,
            _ => 3,
          };
    if (d % checkEvery == 0) add('Pengecekan', d, 9, 30);
  }
  result.sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
  return result;
}

/// Ringkasan rencana otomatis untuk ditampilkan sebelum dibuat.
String autoScheduleSummary(List<CareTask> plan) {
  if (plan.isEmpty) return 'Tidak ada tugas baru (sudah terjadwal).';
  int count(String a) => plan.where((t) => t.activity == a).length;
  final parts = [
    if (count('Penyiraman') > 0) '${count('Penyiraman')}× penyiraman',
    if (count('Pemupukan') > 0) '${count('Pemupukan')}× pemupukan',
    if (count('Pengecekan') > 0) '${count('Pengecekan')}× pengecekan',
  ];
  return '${plan.length} tugas 14 hari ke depan: ${parts.join(', ')}.';
}

List<Plant> samplePlants() => [
  Plant(
    id: 'p1',
    name: 'Tomat Ceri',
    latin: 'Solanum lycopersicum',
    block: 'A',
    plantedAt: '12 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgTomato,
    qty: 48,
    notes: 'Siram 2× sehari pagi & sore. Beri ajir saat tinggi > 40 cm, pangkas tunas air tiap minggu.',
    gallery: galleryPhotos,
  ),
  Plant(
    id: 'p2',
    name: 'Selada Hidroponik',
    latin: 'Lactuca sativa',
    block: 'B',
    plantedAt: '28 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgLettuce,
    qty: 120,
    notes: 'Jaga EC 1,2–1,6 dan pH 5,5–6,5. Panen umur 30–35 hari.',
  ),
  Plant(
    id: 'p3',
    name: 'Cabai Rawit',
    latin: 'Capsicum frutescens',
    block: 'C',
    plantedAt: '5 Nov 2026',
    status: PlantStatus.perhatian,
    photo: imgChili,
    qty: 36,
    notes: 'Daun menguning di bed C2. Cek drainase & kurangi siram, jadwalkan pengecekan hama.',
  ),
  Plant(
    id: 'p4',
    name: 'Paprika Merah',
    latin: 'Capsicum annuum',
    block: 'A',
    plantedAt: '18 Nov 2026',
    status: PlantStatus.sehat,
    photo: imgPaprika,
    qty: 24,
    notes: 'Butuh cahaya penuh 6–8 jam. Pupuk NPK tiap 10 hari.',
  ),
  Plant(
    id: 'p5',
    name: 'Bayam Hijau',
    latin: 'Amaranthus tricolor',
    block: 'B',
    plantedAt: '2 Des 2026',
    status: PlantStatus.sehat,
    photo: imgSpinach,
    qty: 60,
    notes: 'Siram ringan tiap pagi. Panen bertahap mulai umur 25 hari.',
  ),
  Plant(
    id: 'p6',
    name: 'Stroberi',
    latin: 'Fragaria × ananassa',
    block: 'C',
    plantedAt: '20 Okt 2026',
    status: PlantStatus.perhatian,
    photo: imgStrawberry,
    qty: 45,
    notes: 'Beberapa buah busuk karena kelembapan tinggi. Perbaiki sirkulasi udara blok C.',
  ),
];

List<CareTask> sampleTasks() => [
  CareTask(
    id: 't1',
    activity: 'Penyiraman',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: '07.00',
    when: 'today',
    done: true,
  ),
  CareTask(
    id: 't2',
    activity: 'Pengecekan',
    plantName: 'Cabai Rawit',
    block: 'C',
    time: '09.30',
    when: 'today',
  ),
  CareTask(
    id: 't3',
    activity: 'Penyiraman',
    plantName: 'Selada Hidroponik',
    block: 'B',
    time: '10.00',
    when: 'today',
  ),
  CareTask(
    id: 't4',
    activity: 'Pemupukan',
    plantName: 'Paprika Merah',
    block: 'A',
    time: '13.00',
    when: 'today',
  ),
  CareTask(
    id: 't5',
    activity: 'Penyiraman',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: '16.00',
    when: 'today',
  ),
  CareTask(
    id: 't6',
    activity: 'Pemupukan',
    plantName: 'Tomat Ceri',
    block: 'A',
    time: 'Besok · 08.00',
    when: 'upcoming',
  ),
  CareTask(
    id: 't7',
    activity: 'Pengecekan',
    plantName: 'Stroberi',
    block: 'C',
    time: 'Besok · 09.00',
    when: 'upcoming',
  ),
  CareTask(
    id: 't8',
    activity: 'Penyiraman',
    plantName: 'Bayam Hijau',
    block: 'B',
    time: 'Kamis · 07.00',
    when: 'upcoming',
    notif: false,
  ),
  CareTask(
    id: 't9',
    activity: 'Pengecekan',
    plantName: 'Selada Hidroponik',
    block: 'B',
    time: 'Kemarin · 09.00',
    when: 'done',
    done: true,
  ),
];

const sampleGrowth = [
  GrowthLog(
    '21 Des 2026',
    57,
    'Buah mulai memerah, daun sehat. Ajir sudah terpasang.',
    imgTomato,
  ),
  GrowthLog(
    '7 Des 2026',
    38,
    'Bunga pertama muncul. Pemupukan susulan diberikan.',
    imgSprout,
  ),
  GrowthLog('23 Nov 2026', 24, 'Daun sejati 6 helai, batang kokoh.', imgHands),
  GrowthLog(
    '12 Nov 2026',
    12,
    'Pindah tanam dari persemaian ke bed A1.',
    imgSeedling,
  ),
];

const galleryPhotos = [
  imgTomato,
  imgGreenhouse,
  imgSprout,
  imgRows,
  imgHands,
  imgSeedling,
];

// ── Layanan perangkat & API ──────────────────────────────────────────────────
/// Koordinat fallback lama (sebelum perbaikan lokasi). Hanya dipakai
/// untuk migrasi: data tersimpan yang persis koordinat ini dan ditandai
/// fallback dianggap "lokasi belum diatur", bukan lokasi sungguhan.
const legacyFallbackLat = -6.5971;
const legacyFallbackLng = 106.8060;

bool isLegacyFallbackCoord(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    (lat - legacyFallbackLat).abs() < 0.00005 &&
    (lng - legacyFallbackLng).abs() < 0.00005;

String formatCoord(double lat, double lng) =>
    '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

/// API key Pl@ntNet dari build: --dart-define=PLANTNET_API_KEY=...
const plantNetEnvKey = String.fromEnvironment('PLANTNET_API_KEY');

bool isDataPhoto(String photo) => photo.startsWith('data:image');
Uint8List? photoBytes(String photo) {
  if (!isDataPhoto(photo)) return null;
  try {
    return base64Decode(photo.split(',').last);
  } catch (_) {
    return null;
  }
}

/// Ambil foto dari kamera/galeri sungguhan. Hasil dikompresi wajar
/// (maks 1024px, kualitas 72) dan dikembalikan sebagai data-URI base64
/// agar bisa disimpan di penyimpanan lokal dan tampil kembali.
Future<String?> pickPhotoData(BuildContext context, ImageSource source) async {
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 72,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Kamera tidak dapat dibuka. Periksa izin kamera aplikasi.'
                : 'Galeri tidak dapat dibuka. Periksa izin foto aplikasi.',
          ),
        ),
      );
    }
    return null;
  }
}

/// Hasil ambil GPS: koordinat null bila gagal — tidak ada kota/koordinat
/// karangan. [message] menjelaskan keadaan dengan jujur.
class LocationResult {
  const LocationResult(this.lat, this.lng, this.message);
  final double? lat, lng;
  final String message;
  bool get hasLocation => lat != null && lng != null;
}

Future<LocationResult> fetchDeviceLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult(
        null,
        null,
        'Layanan lokasi perangkat mati. Nyalakan GPS, lalu coba lagi.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult(
        null,
        null,
        'Izin lokasi ditolak. Beri izin lokasi agar koordinat dapat diambil.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult(
        null,
        null,
        'Izin lokasi ditolak permanen. Aktifkan di pengaturan perangkat.',
      );
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return LocationResult(
      pos.latitude,
      pos.longitude,
      'GPS perangkat · akurasi ±${pos.accuracy.toStringAsFixed(0)} m',
    );
  } catch (_) {
    return const LocationResult(
      null,
      null,
      'GPS tidak dapat dibaca. Coba lagi di area terbuka.',
    );
  }
}

/// Nama tempat dari respons reverse-geocoding BigDataCloud (gratis,
/// tanpa API key). Null bila tidak ada nama yang masuk akal — UI lalu
/// menampilkan koordinat saja, bukan nama karangan.
String? parsePlaceName(Map<String, dynamic> j) {
  String clean(Object? v) => v is String ? v.trim() : '';
  final city = clean(j['city']);
  final locality = clean(j['locality']);
  final region = clean(j['principalSubdivision']);
  final main = city.isNotEmpty ? city : locality;
  if (main.isEmpty) return region.isEmpty ? null : region;
  if (region.isNotEmpty && region != main) return '$main, $region';
  return main;
}

Future<String?> fetchPlaceName(double lat, double lng) async {
  try {
    final uri = Uri.https(
      'api.bigdatacloud.net',
      '/data/reverse-geocode-client',
      {'latitude': '$lat', 'longitude': '$lng', 'localityLanguage': 'id'},
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    return parsePlaceName(jsonDecode(res.body) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}

/// Dialog isi koordinat manual. Mengembalikan (lat, lng) valid atau null.
Future<(double, double)?> showManualLocationDialog(
  BuildContext context, {
  double? initialLat,
  double? initialLng,
}) {
  final latCtrl = TextEditingController(
    text: initialLat?.toStringAsFixed(6) ?? '',
  );
  final lngCtrl = TextEditingController(
    text: initialLng?.toStringAsFixed(6) ?? '',
  );
  String? error;
  return showDialog<(double, double)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Atur Lokasi Manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan koordinat greenhouse (desimal). Contoh format: '
              'latitude -6.200000, longitude 106.816666.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: latCtrl,
              onChanged: (_) => setLocal(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Latitude (-90 s.d. 90)',
                prefixIcon: Icon(Icons.swap_vert),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: lngCtrl,
              onChanged: (_) => setLocal(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Longitude (-180 s.d. 180)',
                prefixIcon: Icon(Icons.swap_horiz),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AgroColors.error,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          if (initialLat != null &&
              latCtrl.text.trim() == initialLat.toStringAsFixed(6) &&
              lngCtrl.text.trim() == initialLng!.toStringAsFixed(6))
            const SavedIndicator(expand: false)
          else
            ElevatedButton(
              onPressed: () {
                final lat = double.tryParse(
                  latCtrl.text.trim().replaceAll(',', '.'),
                );
                final lng = double.tryParse(
                  lngCtrl.text.trim().replaceAll(',', '.'),
                );
                if (lat == null ||
                    lng == null ||
                    lat < -90 ||
                    lat > 90 ||
                    lng < -180 ||
                    lng > 180) {
                  setLocal(
                    () => error =
                        'Koordinat tidak valid. Periksa kembali angkanya.',
                  );
                  return;
                }
                Navigator.pop(ctx, (lat, lng));
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
              child: const Text('Simpan Lokasi'),
            ),
        ],
      ),
    ),
  );
}

class WeatherData {
  const WeatherData({
    required this.tempC,
    required this.humidity,
    required this.code,
    required this.rainForecast,
    required this.updatedAt,
  });
  final double tempC;
  final int humidity, code;
  final String rainForecast, updatedAt;
  String get condition => weatherCodeLabel(code);
}

String weatherCodeLabel(int code) => switch (code) {
  0 => 'Cerah',
  1 => 'Sebagian cerah',
  2 => 'Cerah berawan',
  3 => 'Berawan',
  45 || 48 => 'Berkabut',
  51 || 53 || 55 => 'Gerimis',
  56 || 57 => 'Gerimis beku',
  61 => 'Hujan ringan',
  63 => 'Hujan sedang',
  65 => 'Hujan lebat',
  66 || 67 => 'Hujan beku',
  71 || 73 || 75 || 77 => 'Salju',
  80 => 'Hujan lokal ringan',
  81 => 'Hujan lokal sedang',
  82 => 'Hujan lokal lebat',
  85 || 86 => 'Hujan salju',
  95 => 'Hujan petir',
  96 || 99 => 'Hujan petir dengan es',
  _ => 'Kondisi tidak diketahui',
};

IconData weatherCodeIcon(int code) => switch (code) {
  0 || 1 => Icons.wb_sunny,
  2 => Icons.wb_cloudy,
  3 || 45 || 48 => Icons.cloud,
  >= 95 => Icons.thunderstorm,
  >= 51 => Icons.umbrella,
  _ => Icons.wb_cloudy,
};

/// Cuaca sungguhan dari Open-Meteo (tanpa API key).
Future<WeatherData> fetchWeather(double lat, double lng) async {
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '$lat',
    'longitude': '$lng',
    'current': 'temperature_2m,relative_humidity_2m,weather_code,precipitation',
    'hourly': 'precipitation_probability,precipitation',
    'forecast_days': '1',
    'timezone': 'auto',
  });
  final res = await http.get(uri).timeout(const Duration(seconds: 15));
  if (res.statusCode != 200) {
    throw Exception('Open-Meteo HTTP ${res.statusCode}');
  }
  final j = jsonDecode(res.body) as Map<String, dynamic>;
  if (j['error'] == true) throw Exception('${j['reason']}');
  final current = j['current'] as Map<String, dynamic>;
  final hourly = (j['hourly'] as Map<String, dynamic>?) ?? const {};
  final times = ((hourly['time'] as List?) ?? const []).cast<String>();
  final probs = ((hourly['precipitation_probability'] as List?) ?? const []);
  final precips = ((hourly['precipitation'] as List?) ?? const []);
  final now = DateTime.now();
  var rain = 'Tidak ada prakiraan hujan hari ini';
  var bestProb = -1;
  for (var i = 0; i < times.length; i++) {
    final t = DateTime.tryParse(times[i]);
    if (t == null || t.isBefore(now.subtract(const Duration(hours: 1)))) {
      continue;
    }
    final prob = i < probs.length ? (probs[i] as num?)?.toInt() ?? 0 : 0;
    final mm = i < precips.length ? (precips[i] as num?)?.toDouble() ?? 0 : 0;
    if ((prob >= 40 || mm > 0) && prob > bestProb) {
      bestProb = prob;
      final hh = t.hour.toString().padLeft(2, '0');
      rain = 'Prakiraan hujan ±$hh.00 · peluang $prob%';
      break;
    }
  }
  final time = (current['time'] as String?) ?? '';
  final hhmm = time.length >= 16
      ? time.substring(11, 16).replaceAll(':', '.')
      : '';
  return WeatherData(
    tempC: (current['temperature_2m'] as num).toDouble(),
    humidity: (current['relative_humidity_2m'] as num).toInt(),
    code: (current['weather_code'] as num).toInt(),
    rainForecast: rain,
    updatedAt: hhmm,
  );
}

List<AiCandidate> parsePlantNetResults(Map<String, dynamic> j) {
  final results = (j['results'] as List?) ?? const [];
  return [
    for (final r in results.take(5))
      if (r is Map<String, dynamic>)
        AiCandidate(
          (((r['species'] as Map?)?['commonNames'] as List?)?.firstOrNull
                  as String?) ??
              ((r['species'] as Map?)?['scientificNameWithoutAuthor']
                      as String? ??
                  'Tanaman tidak dikenal'),
          (r['species'] as Map?)?['scientificNameWithoutAuthor'] as String? ??
              '',
          (r['score'] as num?)?.toDouble() ?? 0,
        ),
  ];
}

/// Identifikasi sungguhan via Pl@ntNet API (multipart upload foto).
Future<List<AiCandidate>> identifyWithPlantNet(
  String photoData,
  String apiKey,
) async {
  final bytes = photoBytes(photoData);
  if (bytes == null) throw Exception('Foto tidak valid.');
  final uri = Uri.https('my-api.plantnet.org', '/v2/identify/all', {
    'api-key': apiKey,
    'lang': 'id',
  });
  final req = http.MultipartRequest('POST', uri)
    ..fields['organs'] = 'auto'
    ..files.add(
      http.MultipartFile.fromBytes('images', bytes, filename: 'tanaman.jpg'),
    );
  final streamed = await req.send().timeout(const Duration(seconds: 45));
  final body = await streamed.stream.bytesToString();
  if (streamed.statusCode != 200) {
    throw Exception(
      'Pl@ntNet HTTP ${streamed.statusCode}. Periksa API key & kuota.',
    );
  }
  final candidates = parsePlantNetResults(
    jsonDecode(body) as Map<String, dynamic>,
  );
  if (candidates.isEmpty) {
    throw Exception('Pl@ntNet tidak menemukan kandidat untuk foto ini.');
  }
  return candidates;
}

/// Kandidat contoh untuk mode demo (tanpa API key) — selalu dilabeli demo.
const demoCandidates = [
  AiCandidate('Tomat Ceri', 'Solanum lycopersicum var. cerasiforme', 0.94),
  AiCandidate('Tomat', 'Solanum lycopersicum', 0.61),
  AiCandidate('Cabai Rawit', 'Capsicum frutescens', 0.23),
];

// ── Theme ────────────────────────────────────────────────────────────────────
ThemeData agroTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AgroColors.primary,
    primary: AgroColors.primary,
    secondary: AgroColors.ai,
    surface: AgroColors.card,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AgroColors.background,
    fontFamily: 'PlusJakartaSans',
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AgroColors.textPrimary,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AgroColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: AgroColors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        height: 1.35,
        color: AgroColors.textSecondary,
      ),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: Color(0xFF8AA295), fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AgroColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AgroColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AgroColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AgroColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AgroColors.error, width: 1.6),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AgroColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AgroColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AgroColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AgroColors.primary,
      side: const BorderSide(color: AgroColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      labelStyle: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      showCheckmark: false,
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
  );
}

// ── Shared components ────────────────────────────────────────────────────────
class PlantThumb extends StatelessWidget {
  const PlantThumb(
    this.photo, {
    super.key,
    this.width,
    this.height,
    this.radius = 16,
  });
  final String photo;
  final double? width, height, radius;
  @override
  Widget build(BuildContext context) {
    final bytes = photoBytes(photo);
    final error = Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AgroColors.secondary, AgroColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.eco, color: Colors.white70, size: 36),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? 16),
      child: photo.startsWith('http')
          ? Image.network(
              photo,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => error,
            )
          : bytes != null
          ? Image.memory(
              bytes,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => error,
            )
          : Image.asset(
              photo,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => error,
            ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final PlantStatus status;
  @override
  Widget build(BuildContext context) {
    final sehat = status == PlantStatus.sehat;
    final fg = sehat ? AgroColors.primary : AgroColors.warning;
    final bg = sehat
        ? AgroColors.primaryContainer
        : AgroColors.warningContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            sehat ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class AgroCard extends StatelessWidget {
  const AgroCard({super.key, required this.child, this.padding, this.onTap});
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A124D31),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AgroColors.card,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: padding ?? const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AgroColors.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AgroColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              action!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

class BackHeader extends StatelessWidget {
  const BackHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.actions,
    this.onBack,
  });
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed:
                onBack ??
                () {
                  if (Navigator.canPop(context)) Navigator.pop(context);
                },
            icon: const Icon(Icons.arrow_back, color: AgroColors.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          ...?actions,
        ],
      ),
    );
  }
}

/// Indikator pengganti tombol Simpan setelah data tersimpan.
class SavedIndicator extends StatelessWidget {
  const SavedIndicator({
    super.key,
    this.label = 'Tersimpan',
    this.expand = true,
  });
  final String label;
  final bool expand;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('saved-indicator'),
    width: expand ? double.infinity : null,
    padding: expand ? null : const EdgeInsets.symmetric(horizontal: 16),
    height: 50,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AgroColors.primaryContainer,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle, size: 19, color: AgroColors.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: AgroColors.primaryDark,
          ),
        ),
      ],
    ),
  );
}

/// Tombol simpan yang hilang (diganti [SavedIndicator]) bila tidak
/// ada perubahan belum tersimpan ([dirty] false).
class SaveButtonOrSaved extends StatelessWidget {
  const SaveButtonOrSaved({
    super.key,
    required this.dirty,
    required this.label,
    required this.onPressed,
    this.saving = false,
    this.enabled = true,
  });
  final bool dirty, saving, enabled;
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    if (!dirty && !saving) return const SavedIndicator();
    return ElevatedButton.icon(
      onPressed: saving || !enabled ? null : onPressed,
      icon: saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.save_outlined, size: 19),
      label: Text(saving ? 'Menyimpan…' : label),
    );
  }
}

class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key, this.onToggle, this.compact = false});
  final CareTask task;
  final VoidCallback? onToggle;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 8),
      child: Row(
        children: [
          // Ikon aktivitas informasional polos (bukan tombol).
          Icon(task.icon, color: task.color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        task.activity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: task.done
                              ? AgroColors.textSecondary
                              : AgroColors.textPrimary,
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (task.auto) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AgroColors.aiContainer,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Otomatis',
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.aiDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  '${task.plantName} · Blok ${task.block}',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                task.time.split(' · ').last,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AgroColors.textSecondary,
                ),
              ),
              if (task.time.contains(' · '))
                Text(
                  task.time.split(' · ').first,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AgroColors.textSecondary,
                  ),
                ),
              if (task.notif)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    size: 14,
                    color: AgroColors.ai,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.done ? AgroColors.primary : Colors.transparent,
                border: Border.all(
                  color: task.done
                      ? AgroColors.primary
                      : const Color(0xFFB9CBC0),
                  width: 1.8,
                ),
              ),
              child: task.done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom navigation floating pill: Beranda, Tanaman, [Pindai],
/// Jadwal, Profil. Pindai adalah aksi utama: lingkaran hijau besar
/// yang pusat vertikalnya SEJAJAR pusat pill (menyatu, hanya
/// menonjol sedikit di atas/bawah), membuka Identifikasi AI —
/// bukan tab. [index] tetap indeks halaman 0..3.
class AgroBottomNav extends StatelessWidget {
  const AgroBottomNav(this.index, {super.key, this.onTap, this.onScan});
  final int index;
  final ValueChanged<int>? onTap;
  final VoidCallback? onScan;

  Widget _item(int i, IconData icon, IconData selectedIcon, String label) {
    final active = index == i;
    final color = active ? AgroColors.primary : AgroColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap == null ? null : () => onTap!(i),
        borderRadius: BorderRadius.circular(99),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: active ? AgroColors.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(active ? selectedIcon : icon, size: 23, color: color),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.15,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: AgroColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A124D31),
                    blurRadius: 22,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  _item(0, Icons.home_outlined, Icons.home, 'Beranda'),
                  _item(1, Icons.eco_outlined, Icons.eco, 'Tanaman'),
                  const SizedBox(width: 76), // ruang tombol Pindai tengah
                  _item(
                    2,
                    Icons.calendar_month_outlined,
                    Icons.calendar_month,
                    'Jadwal',
                  ),
                  _item(3, Icons.person_outline, Icons.person, 'Profil'),
                ],
              ),
            ),
            // Aksi utama: pusat lingkaran sejajar pusat pill (68px),
            // diameter 74px -> menonjol hanya ±3px, menyatu dengan pill.
            Semantics(
              button: true,
              label: 'Pindai tanaman (Identifikasi AI)',
              child: Material(
                color: AgroColors.primary,
                shape: const CircleBorder(
                  side: BorderSide(color: Colors.white, width: 3),
                ),
                elevation: 5,
                shadowColor: const Color(0x40124D31),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('scan-main-action'),
                  onTap: onScan,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 74,
                    height: 74,
                    child: Icon(
                      Icons.document_scanner_outlined,
                      size: 31,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget withNav(
  Widget body,
  int index, {
  VoidCallback? onScan,
  ValueChanged<int>? onTap,
}) => Scaffold(
  body: body,
  bottomNavigationBar: AgroBottomNav(index, onTap: onTap, onScan: onScan),
);

// ── M02 · Authentication ─────────────────────────────────────────────────────
/// Callback auth lokal: kembalikan pesan error, atau null bila berhasil.
typedef AuthCallback = Future<String?> Function({
  required String name,
  required String email,
  required String password,
  required bool register,
});

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.onLogin,
    this.cloudMode = false,
    this.onForgotPassword,
  });
  final AuthCallback? onLogin;

  /// True bila Supabase terkonfigurasi: akun sungguhan, password min. 8,
  /// konfirmasi email aktif, tanpa akun demo terisi.
  final bool cloudMode;
  final Future<String?> Function(String email)? onForgotPassword;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool register = false;
  bool obscure = true;
  bool busy = false;
  String? error;
  String? info;
  final name = TextEditingController();
  late final email = TextEditingController(
    text: widget.cloudMode ? '' : 'ayyasy@agrops.id',
  );
  late final password = TextEditingController(
    text: widget.cloudMode ? '' : 'greenhouse',
  );

  Future<void> submit() async {
    final e = email.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);
    setState(() {
      if (register && name.text.trim().isEmpty) {
        error = 'Nama wajib diisi.';
      } else if (!emailOk) {
        error = 'Format email tidak valid.';
      } else if (password.text.length < (widget.cloudMode ? 8 : 6)) {
        error = 'Password minimal ${widget.cloudMode ? 8 : 6} karakter.';
      } else {
        error = null;
      }
      info = null;
    });
    if (error != null) return;
    setState(() => busy = true);
    final result = await widget.onLogin?.call(
      name: name.text.trim(),
      email: e,
      password: password.text,
      register: register,
    );
    if (!mounted) return;
    setState(() {
      busy = false;
      if (result != null && result.startsWith('INFO:')) {
        info = result.substring(5);
        register = false;
      } else {
        error = result;
      }
    });
  }

  Future<void> forgotPassword() async {
    final e = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      setState(() => error = 'Isi email yang valid dulu untuk reset password.');
      return;
    }
    setState(() => busy = true);
    final result = await widget.onForgotPassword?.call(e);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (result != null && result.startsWith('INFO:')) {
        info = result.substring(5);
        error = null;
      } else {
        error = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AgroColors.secondary, AgroColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 34),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Agrops',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Smart Agriculture & Greenhouse\nOperations Management',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: AgroColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F0EB),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  _authTab(
                    'Masuk',
                    !register,
                    () => setState(() => register = false),
                  ),
                  _authTab(
                    'Daftar',
                    register,
                    () => setState(() => register = true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (register) ...[
              _label('Nama lengkap'),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  hintText: 'Nama staf greenhouse',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
            ],
            _label('Email'),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'nama@agrops.id',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 14),
            _label('Password'),
            TextField(
              controller: password,
              obscureText: obscure,
              decoration: InputDecoration(
                hintText: widget.cloudMode
                    ? 'Minimal 8 karakter'
                    : 'Minimal 6 karakter',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            if (info != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AgroColors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      size: 18,
                      color: AgroColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        info!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AgroColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!register)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : forgotPassword,
                  style: TextButton.styleFrom(
                    foregroundColor: AgroColors.primary,
                  ),
                  child: const Text(
                    'Lupa password?',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
            ElevatedButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(register ? 'Buat Akun' : 'Masuk'),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AgroColors.aiContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 17,
                    color: AgroColors.aiDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.cloudMode
                          ? 'Terhubung ke Supabase — data greenhouse tersinkron antar-staf. '
                                'Pendaftaran baru wajib konfirmasi email.'
                          : 'Mode lokal/demo (Supabase belum terkonfigurasi) — '
                                'akun demo sudah terisi, ketuk Masuk untuk mencoba. '
                                'Data hanya tersimpan di perangkat ini.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AgroColors.aiDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
    ),
  );

  Widget _authTab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AgroColors.primary : AgroColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

// ── M03 · Dashboard ──────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.plants,
    required this.tasks,
    this.onToggleTask,
    this.onOpenAi,
    this.onSeeSchedule,
    this.onSeeAttention,
    this.onOpenPlant,
    this.onOpenPlants,
    this.onOpenProfile,
    this.lat,
    this.lng,
    this.greenhouseName = 'Greenhouse Saya',
    this.placeName,
    this.locationMessage = 'Lokasi belum diatur',
    this.onRefreshLocation,
    this.onSetManualLocation,
    this.userName = 'Ayyasy',
  });
  final List<Plant> plants;
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  final VoidCallback? onOpenAi, onSeeSchedule, onSeeAttention;
  final VoidCallback? onOpenPlants, onOpenProfile;
  final ValueChanged<Plant>? onOpenPlant;

  /// Koordinat greenhouse; null = lokasi belum diatur (cuaca tidak
  /// menampilkan data tempat lain).
  final double? lat, lng;
  final String greenhouseName;
  final String? placeName;
  final String locationMessage, userName;
  final Future<void> Function()? onRefreshLocation;
  final Future<void> Function(double lat, double lng)? onSetManualLocation;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  WeatherData? weather;
  String? weatherError;
  bool loadingWeather = false;
  bool refreshingGps = false;

  List<Plant> get plants => widget.plants;
  List<CareTask> get tasks => widget.tasks;
  ValueChanged<CareTask>? get onToggleTask => widget.onToggleTask;
  VoidCallback? get onOpenAi => widget.onOpenAi;
  VoidCallback? get onSeeSchedule => widget.onSeeSchedule;
  VoidCallback? get onSeeAttention => widget.onSeeAttention;
  ValueChanged<Plant>? get onOpenPlant => widget.onOpenPlant;
  bool get hasLocation => widget.lat != null && widget.lng != null;

  @override
  void initState() {
    super.initState();
    if (hasLocation) loadWeather();
  }

  @override
  void didUpdateWidget(DashboardScreen old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) {
      if (hasLocation) {
        loadWeather();
      } else {
        setState(() {
          weather = null;
          weatherError = null;
          loadingWeather = false;
        });
      }
    }
  }

  Future<void> loadWeather() async {
    if (!hasLocation) return;
    setState(() {
      loadingWeather = true;
      weatherError = null;
    });
    try {
      final w = await fetchWeather(widget.lat!, widget.lng!);
      if (mounted) {
        setState(() {
          weather = w;
          loadingWeather = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loadingWeather = false;
          weatherError =
              'Cuaca tidak dapat dimuat (jaringan / batas API). Coba lagi.';
        });
      }
    }
  }

  Future<void> _ambilGps() async {
    setState(() => refreshingGps = true);
    await widget.onRefreshLocation?.call();
    if (mounted) {
      setState(() => refreshingGps = false);
      if (hasLocation) loadWeather();
    }
  }

  Future<void> _isiManual() async {
    final result = await showManualLocationDialog(
      context,
      initialLat: widget.lat,
      initialLng: widget.lng,
    );
    if (result != null) {
      await widget.onSetManualLocation?.call(result.$1, result.$2);
      if (mounted && hasLocation) loadWeather();
    }
  }

  /// Panel notifikasi: jadwal hari ini yang belum selesai + tanaman
  /// perlu perhatian. Item diketuk membuka jadwal/detail tanaman.
  void _showNotifications() {
    final pending = tasks.where((t) => t.when == 'today' && !t.done).toList();
    final attention = plants
        .where((p) => p.status == PlantStatus.perhatian)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notifikasi', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                pending.isEmpty && attention.isEmpty
                    ? 'Tidak ada pengingat saat ini. Semua jadwal hari ini selesai.'
                    : '${pending.length} jadwal hari ini belum selesai'
                          '${attention.isEmpty ? '' : ' · ${attention.length} tanaman perlu perhatian'}.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final t in pending)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(t.icon, color: t.color),
                        title: Text('${t.activity} · ${t.plantName}'),
                        subtitle: Text('Hari ini ${t.time} · Blok ${t.block}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.pop(ctx);
                          onSeeSchedule?.call();
                        },
                      ),
                    for (final p in attention)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: AgroColors.warning,
                        ),
                        title: Text('${p.name} perlu perhatian'),
                        subtitle: Text('Blok ${p.block} · ${p.qty} tanaman'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.pop(ctx);
                          onOpenPlant?.call(p);
                        },
                      ),
                  ],
                ),
              ),
              if (pending.isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onSeeSchedule?.call();
                  },
                  child: const Text('Buka Jadwal Perawatan'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalQty = plants.fold<int>(0, (s, p) => s + p.qty);
    final today = tasks.where((t) => t.when == 'today').toList();
    final todayPending = today.where((t) => !t.done).length;
    final attention = plants
        .where((p) => p.status == PlantStatus.perhatian)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              InkWell(
                onTap: widget.onOpenProfile,
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  radius: 23,
                  backgroundColor: AgroColors.primaryContainer,
                  child: Text(
                    widget.userName.isEmpty
                        ? 'A'
                        : widget.userName[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AgroColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${widget.userName}',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AgroColors.textPrimary,
                      ),
                    ),
                    InkWell(
                      onTap: widget.onOpenProfile,
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 13,
                            color: AgroColors.secondary,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              hasLocation
                                  ? '${widget.greenhouseName}'
                                        '${widget.placeName == null ? '' : ' · ${widget.placeName}'}'
                                  : '${widget.greenhouseName} · Lokasi belum diatur',
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    onPressed: _showNotifications,
                    tooltip: 'Notifikasi pengingat',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AgroColors.border),
                    ),
                    icon: const Icon(
                      Icons.notifications_none,
                      color: AgroColors.textPrimary,
                    ),
                  ),
                  if (todayPending > 0 || attention.isNotEmpty)
                    Positioned(
                      right: 11,
                      top: 11,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AgroColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Kartu cuaca: Open-Meteo dari koordinat greenhouse/GPS.
          // Tanpa koordinat: state jujur, tidak menampilkan kota lain.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AgroColors.primary, AgroColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: !hasLocation
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.location_off_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Lokasi belum diatur',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Cuaca greenhouse belum dapat ditampilkan karena '
                        'koordinatnya belum diketahui. ${widget.locationMessage}',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: refreshingGps ? null : _ambilGps,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AgroColors.primaryDark,
                                minimumSize: const Size(0, 44),
                              ),
                              icon: refreshingGps
                                  ? const SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : const Icon(Icons.gps_fixed, size: 18),
                              label: const Text(
                                'Ambil GPS',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isiManual,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(
                                  color: Colors.white,
                                  width: 1.4,
                                ),
                                minimumSize: const Size(0, 44),
                              ),
                              icon: const Icon(
                                Icons.edit_location_alt_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Isi Manual',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loadingWeather
                                      ? 'Memuat cuaca…'
                                      : weather == null
                                      ? 'Cuaca tidak tersedia'
                                      : '${weather!.tempC.toStringAsFixed(0)}°C',
                                  style: TextStyle(
                                    fontSize: weather == null ? 26 : 40,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  loadingWeather
                                      ? 'Mengambil data Open-Meteo…'
                                      : weather == null
                                      ? weatherError ?? ''
                                      : '${weather!.condition} · ${weather!.rainForecast}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Ikon cuaca = tombol refresh cuaca sungguhan.
                          IconButton(
                            onPressed: loadingWeather ? null : loadWeather,
                            tooltip: 'Perbarui cuaca',
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.18,
                              ),
                              foregroundColor: const Color(0xFFFFD54F),
                              minimumSize: const Size(58, 58),
                            ),
                            icon: loadingWeather
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    weather == null
                                        ? Icons.cloud_off_outlined
                                        : weatherCodeIcon(weather!.code),
                                    size: 32,
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Info polos (bukan chip): ikon kecil + teks.
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          if (weather != null)
                            _weatherInfo(
                              Icons.water_drop_outlined,
                              'Kelembapan ${weather!.humidity}%',
                            ),
                          _weatherInfo(
                            Icons.my_location,
                            widget.placeName ??
                                formatCoord(widget.lat!, widget.lng!),
                          ),
                          if (weather != null && weather!.updatedAt.isNotEmpty)
                            _weatherInfo(
                              Icons.schedule,
                              'Diperbarui ${weather!.updatedAt}',
                            ),
                          _weatherInfo(
                            Icons.cloud_outlined,
                            'Sumber: Open-Meteo',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.locationMessage,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: refreshingGps ? null : _ambilGps,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.gps_fixed, size: 15),
                            label: const Text(
                              'Perbarui GPS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _isiManual,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.edit_location_alt_outlined,
                              size: 15,
                            ),
                            label: const Text(
                              'Atur Lokasi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (weatherError != null)
                            TextButton.icon(
                              onPressed: loadWeather,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.refresh, size: 15),
                              label: const Text(
                                'Coba lagi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _kpi(
                  context,
                  Icons.eco_outlined,
                  '$totalQty',
                  'Total Tanaman',
                  AgroColors.primary,
                  widget.onOpenPlants,
                ),
                const SizedBox(width: 10),
                _kpi(
                  context,
                  Icons.calendar_month_outlined,
                  '$todayPending',
                  'Jadwal Hari Ini',
                  const Color(0xFF0284C7),
                  onSeeSchedule,
                ),
                const SizedBox(width: 10),
                _kpi(
                  context,
                  Icons.warning_amber_rounded,
                  '${attention.length}',
                  'Perlu Perhatian',
                  AgroColors.warning,
                  onSeeAttention,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // AI banner: seluruh banner diketuk membuka identifikasi.
          InkWell(
            onTap: onOpenAi,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AgroColors.aiDark, AgroColors.ai],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Identifikasi Tanaman AI',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Foto tanaman, dapatkan nama & rekomendasi rawat.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: onOpenAi,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AgroColors.aiDark,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    child: const Text('Scan'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            'Perawatan Hari Ini',
            action: 'Lihat semua',
            onAction: onSeeSchedule,
          ),
          const SizedBox(height: 6),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < today.length; i++) ...[
                  TaskTile(
                    today[i],
                    compact: true,
                    onToggle: () => onToggleTask?.call(today[i]),
                  ),
                  if (i < today.length - 1)
                    const Divider(height: 1, color: AgroColors.border),
                ],
              ],
            ),
          ),
          if (attention.isNotEmpty) ...[
            const SizedBox(height: 20),
            SectionHeader(
              'Perlu Perhatian',
              action: 'Lihat tanaman',
              onAction: onSeeAttention,
            ),
            const SizedBox(height: 8),
            for (final p in attention)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AgroCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => onOpenPlant?.call(p),
                  child: Row(
                    children: [
                      PlantThumb(p.photo, width: 54, height: 54, radius: 16),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Blok ${p.block} · ${p.qty} tanaman',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(p.status),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _weatherInfo(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: Colors.white70),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    ],
  );

  Widget _kpi(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 9),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AgroColors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M04 · Daftar Tanaman ─────────────────────────────────────────────────────
class PlantListScreen extends StatefulWidget {
  const PlantListScreen({
    super.key,
    required this.plants,
    required this.tasks,
    this.initialFilter = 'Semua',
    this.onOpenPlant,
    this.onAddPlant,
    this.onEditPlant,
  });
  final List<Plant> plants;
  final List<CareTask> tasks;
  final String initialFilter;
  final ValueChanged<Plant>? onOpenPlant;
  final VoidCallback? onAddPlant;
  final ValueChanged<Plant>? onEditPlant;
  @override
  State<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends State<PlantListScreen> {
  String query = '';
  final searchCtrl = TextEditingController();
  late String filter = widget.initialFilter;
  static const filters = [
    'Semua',
    'Blok A',
    'Blok B',
    'Blok C',
    'Sehat',
    'Perlu Perhatian',
  ];

  List<Plant> get visible => widget.plants.where((p) {
    final q = query.toLowerCase();
    final matchQ =
        q.isEmpty ||
        p.name.toLowerCase().contains(q) ||
        p.latin.toLowerCase().contains(q);
    final matchF = switch (filter) {
      'Semua' => true,
      'Sehat' => p.status == PlantStatus.sehat,
      'Perlu Perhatian' => p.status == PlantStatus.perhatian,
      _ => 'Blok ${p.block}' == filter,
    };
    return matchQ && matchF;
  }).toList();

  String nextSchedule(Plant p) {
    final t = widget.tasks
        .where((t) => t.plantName == p.name && !t.done)
        .firstOrNull;
    if (t == null) return 'Tidak ada jadwal terdekat';
    final when = t.when == 'today' ? 'Hari ini' : t.time.split(' · ').first;
    final time = t.when == 'today' ? t.time : t.time.split(' · ').last;
    return '${t.activity} · $when $time';
  }

  @override
  Widget build(BuildContext context) {
    final list = visible;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tanaman',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.plants.length} bed aktif · 3 blok greenhouse',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onAddPlant,
                      style: IconButton.styleFrom(
                        backgroundColor: AgroColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: searchCtrl,
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    hintText: 'Cari tanaman…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () => setState(() {
                              query = '';
                              searchCtrl.clear();
                            }),
                            icon: const Icon(Icons.close),
                            tooltip: 'Hapus pencarian',
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in filters)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              f,
                              style: TextStyle(
                                color: filter == f
                                    ? Colors.white
                                    : AgroColors.textSecondary,
                              ),
                            ),
                            selected: filter == f,
                            onSelected: (_) => setState(() => filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? _emptyState(context)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _plantCard(context, list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _plantCard(BuildContext context, Plant p) {
    return AgroCard(
      padding: const EdgeInsets.all(12),
      onTap: () => widget.onOpenPlant?.call(p),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlantThumb(p.photo, width: 82, height: 96, radius: 14),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AgroColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.onEditPlant != null)
                      IconButton(
                        onPressed: () => widget.onEditPlant!(p),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: AgroColors.primary,
                        ),
                        tooltip: 'Edit tanaman ${p.name}',
                        visualDensity: VisualDensity.compact,
                      ),
                    const Icon(
                      Icons.chevron_right,
                      color: AgroColors.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
                Text(
                  p.latin,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: AgroColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(p.status),
                    Text(
                      'Blok ${p.block} · ${p.qty} tanaman',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AgroColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 15,
                      color: AgroColors.secondary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        nextSchedule(p),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off,
              size: 44,
              color: AgroColors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              'Tanaman tidak ditemukan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba ubah kata kunci atau filter yang dipilih.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AgroColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() {
                query = '';
                searchCtrl.clear();
                filter = 'Semua';
              }),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: const Text('Reset Filter'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M05 · Detail Tanaman ─────────────────────────────────────────────────────
class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({
    super.key,
    required this.plant,
    required this.tasks,
    this.onToggleTask,
    this.onEdit,
    this.onDelete,
    this.onOpenGrowth,
    this.growthLogs = sampleGrowth,
    this.onGalleryChanged,
    this.onGalleryPhotoAdded,
    this.onGalleryPhotoRemoved,
    this.onAutoSchedule,
    this.onEditGrowthLog,
    this.onGalleryPhotoReplaced,
    this.initialTab = 0,
  });
  final Plant plant;
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  final Future<Plant?> Function()? onEdit;
  final VoidCallback? onDelete, onOpenGrowth;
  final List<GrowthLog> growthLogs;
  final VoidCallback? onGalleryChanged;

  /// Mode Supabase: foto galeri baru (data-URI) untuk diunggah root.
  final ValueChanged<String>? onGalleryPhotoAdded;

  /// Mode Supabase: entri galeri + path storage-nya untuk dihapus root.
  final void Function(String entry, String path)? onGalleryPhotoRemoved;

  /// Buat jadwal otomatis untuk tanaman ini; kembalikan jumlah tugas baru.
  final int Function(Plant plant)? onAutoSchedule;

  /// Log pertumbuhan diedit (log lama, log baru).
  final void Function(GrowthLog oldLog, GrowthLog newLog)? onEditGrowthLog;

  /// Foto dokumentasi diganti: indeks + data-URI foto baru.
  final void Function(int index, String data)? onGalleryPhotoReplaced;
  final int initialTab;
  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  late Plant _plant = widget.plant;
  late int tab = widget.initialTab; // 0 Jadwal · 1 Riwayat · 2 Galeri

  Future<void> addGalleryPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final data = await pickPhotoData(context, source);
    if (data != null && mounted) {
      if (widget.onGalleryPhotoAdded != null) {
        // Root mengunggah ke Storage lalu memperbarui galeri + signed URL.
        widget.onGalleryPhotoAdded!(data);
        setState(() {});
      } else {
        setState(() => _plant.gallery.insert(0, data));
        widget.onGalleryChanged?.call();
      }
    }
  }

  Future<void> replaceGalleryPhoto(int index) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Ganti foto dokumentasi',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final data = await pickPhotoData(context, source);
    if (data == null || !mounted) return;
    if (widget.onGalleryPhotoReplaced != null) {
      widget.onGalleryPhotoReplaced!(index, data);
      setState(() {});
    } else {
      setState(() => _plant.gallery[index] = data);
      widget.onGalleryChanged?.call();
    }
  }

  Future<void> confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.delete_outline,
          color: AgroColors.error,
          size: 32,
        ),
        title: const Text('Hapus tanaman?'),
        content: Text(
          '${_plant.name} beserta jadwal dan riwayatnya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AgroColors.error,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = _plant;
    final plantTasks = widget.tasks
        .where((t) => t.plantName == p.name)
        .toList();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              PlantThumb(
                p.photo,
                width: double.infinity,
                height: 272,
                radius: 0,
              ),
              Container(
                height: 272,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _glassBtn(Icons.arrow_back, () {
                        if (Navigator.canPop(context)) Navigator.pop(context);
                      }),
                      const Spacer(),
                      if (widget.onEdit != null) ...[
                        _glassBtn(Icons.edit_outlined, () async {
                          final edited = await widget.onEdit?.call();
                          if (edited != null && mounted) {
                            setState(() => _plant = edited);
                          }
                        }),
                        const SizedBox(width: 8),
                      ],
                      if (widget.onDelete != null)
                        _glassBtn(Icons.delete_outline, confirmDelete),
                    ],
                  ),
                ),
              ),
              Positioned(left: 20, bottom: 16, child: StatusBadge(p.status)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.latin,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontStyle: FontStyle.italic,
                              color: AgroColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Blok ${p.block}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AgroColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _info(
                      context,
                      Icons.calendar_month_outlined,
                      'Tanggal Tanam',
                      p.plantedAt,
                    ),
                    const SizedBox(width: 10),
                    _info(
                      context,
                      Icons.eco_outlined,
                      'Jumlah',
                      '${p.qty} tanaman',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _info(
                      context,
                      Icons.my_location,
                      'Koordinat GPS',
                      p.lat == null || p.lng == null
                          ? 'Belum diambil'
                          : formatCoord(p.lat!, p.lng!),
                    ),
                    const SizedBox(width: 10),
                    _info(
                      context,
                      Icons.thermostat_outlined,
                      'Kondisi Ideal',
                      '24–30°C · 70%',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AgroColors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.tips_and_updates_outlined,
                        color: AgroColors.primary,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rekomendasi Perawatan Awal',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AgroColors.primaryDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.notes,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AgroColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F0EB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => tab = i),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                ['Jadwal', 'Riwayat', 'Galeri'][i],
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: tab == i
                                      ? AgroColors.primary
                                      : AgroColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (tab == 0) ...[
                  if (widget.onAutoSchedule != null) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        final created = widget.onAutoSchedule!(p);
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              created == 0
                                  ? 'Jadwal otomatis sudah ada — tidak ada tugas baru.'
                                  : '$created tugas otomatis dibuat untuk ${p.name}.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.auto_fix_high_outlined, size: 19),
                      label: const Text('Buat Jadwal Otomatis'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  AgroCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: plantTasks.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'Belum ada jadwal untuk tanaman ini.',
                              style: TextStyle(color: AgroColors.textSecondary),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < plantTasks.length; i++) ...[
                                TaskTile(
                                  plantTasks[i],
                                  compact: true,
                                  onToggle: () => setState(
                                    () => widget.onToggleTask?.call(
                                      plantTasks[i],
                                    ),
                                  ),
                                ),
                                if (i < plantTasks.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: AgroColors.border,
                                  ),
                              ],
                            ],
                          ),
                  ),
                ] else if (tab == 1) ...[
                  for (final log in widget.growthLogs.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AgroCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            PlantThumb(
                              log.photo,
                              width: 54,
                              height: 54,
                              radius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.date,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    log.note,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _heightChip(log.heightCm),
                            if (widget.onEditGrowthLog != null)
                              IconButton(
                                onPressed: () async {
                                  final edited = await showGrowthLogSheet(
                                    context,
                                    existing: log,
                                  );
                                  if (edited != null && mounted) {
                                    widget.onEditGrowthLog!(log, edited);
                                    setState(() {});
                                  }
                                },
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AgroColors.primary,
                                ),
                                tooltip: 'Edit log pertumbuhan',
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (widget.onOpenGrowth != null)
                    OutlinedButton.icon(
                      onPressed: widget.onOpenGrowth,
                      icon: const Icon(Icons.timeline, size: 19),
                      label: const Text('Lihat Riwayat Lengkap'),
                    ),
                ] else ...[
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Dokumentasi foto tanaman ini',
                          style: TextStyle(
                            fontSize: 13,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: addGalleryPhoto,
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text('Tambah Foto'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (p.gallery.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Belum ada dokumentasi foto. Ketuk Tambah Foto.',
                        style: TextStyle(color: AgroColors.textSecondary),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: p.gallery.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemBuilder: (_, i) => Stack(
                        fit: StackFit.expand,
                        children: [
                          InkWell(
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (ctx) => Dialog(
                                insetPadding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PlantThumb(
                                      p.gallery[i],
                                      width: double.infinity,
                                      height: 360,
                                      radius: 12,
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Tutup'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            child: PlantThumb(p.gallery[i], radius: 14),
                          ),
                          Positioned(
                            left: 2,
                            top: 2,
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => replaceGalleryPhoto(i),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (isDataPhoto(p.gallery[i]) ||
                              (i < p.galleryPaths.length &&
                                  p.galleryPaths[i].isNotEmpty))
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Material(
                                color: Colors.black.withValues(alpha: 0.45),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    final entry = p.gallery[i];
                                    final path = i < p.galleryPaths.length
                                        ? p.galleryPaths[i]
                                        : '';
                                    setState(() {
                                      p.gallery.removeAt(i);
                                      if (i < p.galleryPaths.length) {
                                        p.galleryPaths.removeAt(i);
                                      }
                                    });
                                    if (path.isNotEmpty) {
                                      widget.onGalleryPhotoRemoved?.call(
                                        entry,
                                        path,
                                      );
                                    } else {
                                      widget.onGalleryChanged?.call();
                                    }
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback? onTap) => Material(
    color: Colors.white.withValues(alpha: 0.92),
    shape: const CircleBorder(),
    child: IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: AgroColors.textPrimary, size: 21),
    ),
  );

  Widget _heightChip(double cm) => Text(
    '${cm.toStringAsFixed(0)} cm',
    style: const TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w800,
      color: AgroColors.primary,
    ),
  );

  Widget _info(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AgroColors.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AgroColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── M06 · Form Tanaman ───────────────────────────────────────────────────────
class PlantFormScreen extends StatefulWidget {
  const PlantFormScreen({super.key, this.initial, this.fromAi = false});
  final Plant? initial;
  final bool fromAi;
  @override
  State<PlantFormScreen> createState() => _PlantFormScreenState();
}

class _PlantFormScreenState extends State<PlantFormScreen> {
  late final name = TextEditingController(text: widget.initial?.name ?? '');
  late final qty = TextEditingController(text: '${widget.initial?.qty ?? 24}');
  late final notes = TextEditingController(text: widget.initial?.notes ?? '');
  late String block = widget.initial?.block ?? 'A';
  late PlantStatus status = widget.initial?.status ?? PlantStatus.sehat;
  late String photo = widget.initial?.photo ?? imgSeedling;
  late String plantedAt =
      widget.initial?.plantedAt ?? formatTanggalId(DateTime.now());
  late double? lat = widget.initial?.lat;
  late double? lng = widget.initial?.lng;
  String gpsMessage = 'Koordinat belum diambil';
  bool gpsLoading = false;
  late bool autoSchedule = true; // dari scan selalu aktif (lihat build)
  bool saving = false;
  Plant? savedPlant;
  late String savedSnapshot = _snapshot();

  bool get editing => widget.initial != null && !widget.fromAi;
  String _snapshot() =>
      '${name.text}|${qty.text}|${notes.text}|$block|${status.name}|'
      '$plantedAt|$photo|$lat|$lng|$autoSchedule';
  bool get dirty => _snapshot() != savedSnapshot;

  @override
  void initState() {
    super.initState();
    for (final c in [name, qty, notes]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
    if (widget.initial == null || widget.fromAi) {
      WidgetsBinding.instance.addPostFrameCallback((_) => refreshGps());
    } else {
      gpsMessage = lat == null
          ? 'Koordinat belum diambil untuk tanaman ini'
          : 'Koordinat tersimpan untuk tanaman ini';
    }
  }

  Future<void> refreshGps() async {
    setState(() => gpsLoading = true);
    final r = await fetchDeviceLocation();
    if (!mounted) return;
    setState(() {
      if (r.hasLocation) {
        lat = r.lat;
        lng = r.lng;
      }
      gpsMessage = r.hasLocation
          ? r.message
          : '${r.message} Koordinat tanaman tetap belum diatur.';
      gpsLoading = false;
    });
  }

  Future<void> pickPhoto(ImageSource source) async {
    final data = await pickPhotoData(context, source);
    if (data != null && mounted) setState(() => photo = data);
  }

  bool get valid => name.text.trim().isNotEmpty;

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d != null) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      setState(() => plantedAt = '${d.day} ${months[d.month - 1]} ${d.year}');
    }
  }

  Plant _buildPlant() {
    final base = widget.initial;
    return Plant(
      id:
          savedPlant?.id ??
          base?.id ??
          'p${DateTime.now().millisecondsSinceEpoch}',
      name: name.text.trim(),
      latin: base?.latin ?? 'Spesies belum teridentifikasi',
      block: block,
      plantedAt: plantedAt,
      status: status,
      photo: photo,
      qty: int.tryParse(qty.text) ?? 1,
      notes: notes.text.trim(),
      lat: lat,
      lng: lng,
      gallery: [
        photo,
        ...?base?.gallery.where((g) => g != photo && g != base.photo),
      ],
      photoPath: base?.photoPath,
      galleryPaths: base?.galleryPaths ?? const [],
      autoSchedule: autoSchedule,
    );
  }

  void save() {
    if (saving || !valid) return;
    if (editing) {
      // Edit: tetap di form, tombol Simpan hilang diganti Tersimpan;
      // hasil dikembalikan saat user kembali.
      setState(() {
        saving = true;
        savedPlant = _buildPlant();
        savedSnapshot = _snapshot();
        saving = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${savedPlant!.name} tersimpan.')));
      return;
    }
    setState(() => saving = true);
    Navigator.pop(context, _buildPlant());
  }

  void _back() => Navigator.pop(context, savedPlant);

  @override
  Widget build(BuildContext context) {
    return PopScope<Plant>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              BackHeader(
                editing ? 'Edit Tanaman' : 'Tambah Tanaman',
                onBack: _back,
                subtitle: widget.fromAi
                    ? 'Terisi dari hasil AI — periksa sebelum simpan'
                    : 'Lengkapi data tanaman greenhouse',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Stack(
                      children: [
                        PlantThumb(
                          photo,
                          width: double.infinity,
                          height: 148,
                          radius: 20,
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Row(
                            children: [
                              _photoBtn(
                                Icons.photo_camera_outlined,
                                'Kamera',
                                ImageSource.camera,
                              ),
                              const SizedBox(width: 8),
                              _photoBtn(
                                Icons.photo_library_outlined,
                                'Galeri',
                                ImageSource.gallery,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _label('Nama tanaman *'),
                    TextField(
                      controller: name,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'cth. Tomat Ceri',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Blok greenhouse *'),
                              DropdownButtonFormField<String>(
                                initialValue: block,
                                decoration: const InputDecoration(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'A',
                                    child: Text('Blok A'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'B',
                                    child: Text('Blok B'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'C',
                                    child: Text('Blok C'),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => block = v ?? 'A'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Jumlah tanaman'),
                              TextField(
                                controller: qty,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  suffixText: 'tanaman',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _label('Tanggal tanam'),
                    InkWell(
                      onTap: pickDate,
                      borderRadius: BorderRadius.circular(18),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.calendar_month_outlined),
                          suffixIcon: Icon(Icons.arrow_drop_down),
                        ),
                        child: Text(
                          plantedAt,
                          style: const TextStyle(fontSize: 14.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _label('Status tanaman'),
                    Row(
                      children: [
                        _statusOption(PlantStatus.sehat),
                        const SizedBox(width: 10),
                        _statusOption(PlantStatus.perhatian),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _label('Catatan perawatan awal'),
                    TextField(
                      controller: notes,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'cth. Siram 2× sehari, beri ajir saat > 40 cm…',
                      ),
                    ),
                    if (!editing) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AgroColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.fromAi
                                            ? 'Jadwal otomatis sejak scan'
                                            : 'Buat jadwal otomatis',
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        '${plantCategoryOf(name.text, widget.initial?.latin ?? '').label} · '
                                        '14 hari ke depan',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                if (widget.fromAi)
                                  const Icon(
                                    Icons.check_circle,
                                    color: AgroColors.primary,
                                    size: 26,
                                  )
                                else
                                  Switch(
                                    value: autoSchedule,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: AgroColors.primary,
                                    onChanged: (v) =>
                                        setState(() => autoSchedule = v),
                                  ),
                              ],
                            ),
                            if (autoSchedule)
                              Text(
                                autoScheduleSummary(
                                  generateAutoTasks(
                                    plantId: 'pratinjau',
                                    plantName: name.text.trim().isEmpty
                                        ? 'Tanaman'
                                        : name.text.trim(),
                                    latin: widget.initial?.latin ?? '',
                                    block: block,
                                    status: status,
                                    plantedAt: parseTanggalId(plantedAt),
                                    from: DateTime.now(),
                                    idFactory: () => 'pratinjau',
                                  ),
                                ),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: AgroColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AgroColors.aiContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.my_location,
                            color: AgroColors.aiDark,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Koordinat GPS tanaman',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: AgroColors.aiDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  gpsLoading
                                      ? 'Mengambil lokasi perangkat…'
                                      : lat == null || lng == null
                                      ? 'Belum diatur · $gpsMessage'
                                      : '${formatCoord(lat!, lng!)} · $gpsMessage',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AgroColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: gpsLoading ? null : refreshGps,
                            icon: gpsLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.gps_fixed,
                                    color: AgroColors.ai,
                                  ),
                            tooltip: 'Ambil GPS perangkat',
                          ),
                          IconButton(
                            onPressed: () async {
                              final result = await showManualLocationDialog(
                                context,
                                initialLat: lat,
                                initialLng: lng,
                              );
                              if (result != null && mounted) {
                                setState(() {
                                  lat = result.$1;
                                  lng = result.$2;
                                  gpsMessage = 'Diisi manual';
                                });
                              }
                            },
                            icon: const Icon(
                              Icons.edit_location_alt_outlined,
                              color: AgroColors.ai,
                            ),
                            tooltip: 'Isi koordinat manual',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: editing
                    ? SaveButtonOrSaved(
                        dirty: dirty,
                        saving: saving,
                        enabled: valid,
                        label: 'Simpan Perubahan',
                        onPressed: save,
                      )
                    : ElevatedButton.icon(
                        onPressed: valid && !saving ? save : null,
                        icon: const Icon(Icons.save_outlined, size: 20),
                        label: const Text('Simpan Tanaman'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoBtn(IconData icon, String label, ImageSource source) => Expanded(
    child: ElevatedButton.icon(
      onPressed: () => pickPhoto(source),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        foregroundColor: AgroColors.primaryDark,
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    ),
  );

  Widget _statusOption(PlantStatus s) {
    final active = status == s;
    final color = s == PlantStatus.sehat
        ? AgroColors.primary
        : AgroColors.warning;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => status = s),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active ? color : AgroColors.border,
              width: active ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                s == PlantStatus.sehat
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 7),
              Text(
                s.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: active ? color : AgroColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AgroColors.textPrimary,
      ),
    ),
  );
}

// ── M07 · Jadwal Perawatan ───────────────────────────────────────────────────
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.tasks,
    this.onToggleTask,
    this.plants = const [],
    this.onSaveTask,
    this.onDeleteTask,
    this.onAutoSchedule,
    this.initialTab = 0,
  });
  final List<CareTask> tasks;
  final ValueChanged<CareTask>? onToggleTask;
  final List<Plant> plants;
  final ValueChanged<CareTask>? onSaveTask;
  final ValueChanged<CareTask>? onDeleteTask;

  /// Buat jadwal otomatis untuk tanaman; kembalikan jumlah tugas baru.
  final int Function(Plant plant)? onAutoSchedule;
  final int initialTab;
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late int tab = widget.initialTab; // 0 Hari Ini · 1 Mendatang · 2 Selesai

  Future<void> editTask([CareTask? existing]) async {
    var activity = existing?.activity ?? 'Penyiraman';
    var plantName =
        existing?.plantName ??
        (widget.plants.isNotEmpty ? widget.plants.first.name : 'Tomat Ceri');
    var block = existing?.block ?? 'A';
    var date =
        existing?.scheduledAt ??
        scheduledAtFor(
          existing?.when ?? 'today',
          existing?.time ?? '07.00',
          DateTime.now(),
        );
    var notif = existing?.notif ?? true;
    final time = TextEditingController(
      text: existing == null ? '07.00' : existing.time.split(' · ').last,
    );
    final plantNames = {
      for (final p in widget.plants) p.name,
      plantName,
    }.toList();
    CareTask? saved = existing;
    String snapshot() =>
        '$activity|$plantName|$block|${time.text}|'
        '${date.year}-${date.month}-${date.day}|$notif';
    var savedSnapshot = existing == null ? null : snapshot();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final dirty = snapshot() != savedSnapshot;
          void save() {
            final clock = scheduledAtFor('today', time.text, DateTime.now());
            final at = DateTime(
              date.year,
              date.month,
              date.day,
              clock.hour,
              clock.minute,
            );
            final (whenKey, label) = taskWhenLabel(at, DateTime.now());
            final task =
                saved ??
                CareTask(
                  id: newUuid(),
                  activity: activity,
                  plantName: plantName,
                  block: block,
                  time: label,
                  when: whenKey,
                  notif: notif,
                );
            task
              ..activity = activity
              ..plantName = plantName
              ..block = block
              ..time = label
              ..when = whenKey
              ..scheduledAt = at
              ..notif = notif;
            widget.onSaveTask?.call(task);
            setSheet(() {
              saved = task;
              savedSnapshot = snapshot();
            });
            setState(() {});
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null && saved == null
                      ? 'Tambah Jadwal'
                      : 'Edit Jadwal',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: activity,
                  decoration: const InputDecoration(labelText: 'Aktivitas'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Penyiraman',
                      child: Text('Penyiraman'),
                    ),
                    DropdownMenuItem(
                      value: 'Pemupukan',
                      child: Text('Pemupukan'),
                    ),
                    DropdownMenuItem(
                      value: 'Pengecekan',
                      child: Text('Pengecekan'),
                    ),
                  ],
                  onChanged: (v) => setSheet(() => activity = v ?? activity),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: plantName,
                  decoration: const InputDecoration(labelText: 'Tanaman'),
                  items: [
                    for (final n in plantNames)
                      DropdownMenuItem(value: n, child: Text(n)),
                  ],
                  onChanged: (v) => setSheet(() {
                    plantName = v ?? plantName;
                    final match = widget.plants
                        .where((p) => p.name == plantName)
                        .firstOrNull;
                    if (match != null) block = match.block;
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: block,
                        decoration: const InputDecoration(labelText: 'Blok'),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('Blok A')),
                          DropdownMenuItem(value: 'B', child: Text('Blok B')),
                          DropdownMenuItem(value: 'C', child: Text('Blok C')),
                        ],
                        onChanged: (v) => setSheet(() => block = v ?? block),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: time,
                        onChanged: (_) => setSheet(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Waktu',
                          hintText: '07.00',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setSheet(() => date = picked);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal',
                      suffixIcon: Icon(Icons.calendar_month_outlined),
                    ),
                    child: Text(
                      formatTanggalId(date),
                      style: const TextStyle(fontSize: 14.5),
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pengingat notifikasi'),
                  value: notif,
                  onChanged: (v) => setSheet(() => notif = v),
                ),
                const SizedBox(height: 8),
                SaveButtonOrSaved(
                  dirty: dirty,
                  label: existing == null && saved == null
                      ? 'Tambah Jadwal'
                      : 'Simpan',
                  onPressed: save,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(saved == null ? 'Batal' : 'Tutup'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Pilih tanaman, tampilkan ringkasan rencana, lalu buat otomatis.
  Future<void> autoSchedule() async {
    if (widget.plants.isEmpty || widget.onAutoSchedule == null) return;
    var plant = widget.plants.first;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final plan = generateAutoTasks(
            plantId: plant.id,
            plantName: plant.name,
            latin: plant.latin,
            block: plant.block,
            status: plant.status,
            plantedAt: parseTanggalId(plant.plantedAt),
            from: DateTime.now(),
            existing: widget.tasks,
            idFactory: () => 'pratinjau',
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Otomatis',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Aturan mengikuti kategori tanaman dan statusnya. '
                  'Tugas yang sudah ada tidak dibuat ulang.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AgroColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Plant>(
                  initialValue: plant,
                  decoration: const InputDecoration(labelText: 'Tanaman'),
                  items: [
                    for (final p in widget.plants)
                      DropdownMenuItem(
                        value: p,
                        child: Text('${p.name} · Blok ${p.block}'),
                      ),
                  ],
                  onChanged: (v) => setSheet(() => plant = v ?? plant),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AgroColors.aiContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    '${plantCategoryOf(plant.name, plant.latin).label}'
                    '${plant.status == PlantStatus.perhatian ? ' · perlu perhatian: pengecekan tiap hari' : ''}\n'
                    '${autoScheduleSummary(plan)}',
                    style: const TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: plan.isEmpty
                      ? null
                      : () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.auto_fix_high_outlined, size: 19),
                  label: const Text('Buat Jadwal Otomatis'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    final created = widget.onAutoSchedule!(plant);
    setState(() => tab = 1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created == 0
              ? 'Jadwal otomatis ${plant.name} sudah ada.'
              : '$created tugas otomatis dibuat untuk ${plant.name}.',
        ),
      ),
    );
  }

  Future<void> confirmDeleteTask(CareTask t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus jadwal?'),
        content: Text('${t.activity} ${t.plantName} pukul ${t.time} dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AgroColors.error,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) setState(() => widget.onDeleteTask?.call(t));
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.tasks.where((t) => t.when == 'today').toList();
    final upcoming = widget.tasks
        .where((t) => t.when == 'upcoming' && !t.done)
        .toList();
    final done = widget.tasks.where((t) => t.done).toList();
    final lists = [today, upcoming, done];
    final counts = [today.length, upcoming.length, done.length];
    final doneToday = today.where((t) => t.done).length;
    final progress = today.isEmpty ? 0.0 : doneToday / today.length;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Perawatan',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  formatTanggalId(DateTime.now()),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (widget.onAutoSchedule != null) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: autoSchedule,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            textStyle: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(
                            Icons.auto_fix_high_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Otomatis',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => editTask(),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          textStyle: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Tambah Manual',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AgroColors.primaryDark, AgroColors.primary],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Progres hari ini',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            '$doneToday/${today.length} selesai',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 9,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF7BE3A8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        today.length - doneToday == 0
                            ? 'Semua perawatan hari ini beres. Kerja bagus!'
                            : '${today.length - doneToday} tugas lagi — berikutnya ${today.where((t) => !t.done).firstOrNull?.activity ?? ''} pukul ${today.where((t) => !t.done).firstOrNull?.time ?? ''}.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F0EB),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => tab = i),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                '${['Hari Ini', 'Mendatang', 'Selesai'][i]} (${counts[i]})',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: tab == i
                                      ? AgroColors.primary
                                      : AgroColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lists[tab].isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_available,
                          size: 42,
                          color: AgroColors.textSecondary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Tidak ada jadwal di sini',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Jadwal baru akan muncul otomatis.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    itemCount: lists[tab].length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final t = lists[tab][i];
                      return AgroCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        onTap: () => editTask(t),
                        child: Column(
                          children: [
                            TaskTile(
                              t,
                              onToggle: () =>
                                  setState(() => widget.onToggleTask?.call(t)),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => editTask(t),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Edit'),
                                ),
                                TextButton.icon(
                                  onPressed: () => confirmDeleteTask(t),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AgroColors.error,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 17,
                                  ),
                                  label: const Text('Hapus'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── M08 · Riwayat Pertumbuhan ────────────────────────────────────────────────

/// Sheet tambah/edit log pertumbuhan. Tombol Simpan hilang diganti
/// "Tersimpan ✓" setelah simpan; muncul lagi bila isian diubah.
/// Mengembalikan log tersimpan terakhir, atau null bila batal tanpa simpan.
Future<GrowthLog?> showGrowthLogSheet(
  BuildContext context, {
  GrowthLog? existing,
  void Function(GrowthLog log, bool isNew)? onSaved,
}) async {
  final height = TextEditingController(
    text: existing == null ? '' : existing.heightCm.toStringAsFixed(0),
  );
  final note = TextEditingController(text: existing?.note ?? '');
  String? photo = existing?.photo;
  GrowthLog? saved = existing;
  var isNew = existing == null;
  String snapshot() => '${height.text}|${note.text}|$photo';
  var savedSnapshot = existing == null ? null : snapshot();
  final result = await showModalBottomSheet<GrowthLog>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final dirty = snapshot() != savedSnapshot;
        void save() {
          if (height.text.trim().isEmpty) return;
          final log = GrowthLog(
            saved?.date ?? formatTanggalId(DateTime.now()),
            double.tryParse(height.text.replaceAll(',', '.')) ?? 0,
            note.text.trim().isEmpty
                ? 'Dokumentasi pertumbuhan terbaru.'
                : note.text.trim(),
            photo ?? imgSprout,
            id: saved?.id ?? '',
            photoPath: photo == saved?.photo ? saved?.photoPath : null,
          );
          onSaved?.call(log, isNew);
          setSheet(() {
            saved = log;
            isNew = false;
            savedSnapshot = snapshot();
          });
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                existing == null
                    ? 'Tambah Log Pertumbuhan'
                    : 'Edit Log Pertumbuhan',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: height,
                keyboardType: TextInputType.number,
                onChanged: (_) => setSheet(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tinggi tanaman',
                  suffixText: 'cm',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                maxLines: 2,
                onChanged: (_) => setSheet(() {}),
                decoration: const InputDecoration(labelText: 'Catatan kondisi'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (photo != null) ...[
                    PlantThumb(photo!, width: 52, height: 52, radius: 12),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final data = await pickPhotoData(
                          ctx,
                          ImageSource.camera,
                        );
                        if (data != null) setSheet(() => photo = data);
                      },
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Foto Kamera'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final data = await pickPhotoData(
                          ctx,
                          ImageSource.gallery,
                        );
                        if (data != null) setSheet(() => photo = data);
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Galeri'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SaveButtonOrSaved(
                dirty: dirty,
                label: 'Simpan Log',
                enabled: height.text.trim().isNotEmpty,
                onPressed: save,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, saved),
                child: Text(saved == null ? 'Batal' : 'Tutup'),
              ),
            ],
          ),
        );
      },
    ),
  );
  return result;
}

class GrowthScreen extends StatefulWidget {
  const GrowthScreen({
    super.key,
    this.plantName = 'Tomat Ceri',
    this.logs = sampleGrowth,
    this.onAddLog,
    this.onEditLog,
    this.block = 'A',
  });
  final String plantName, block;
  final List<GrowthLog> logs;
  final ValueChanged<GrowthLog>? onAddLog;
  final void Function(GrowthLog oldLog, GrowthLog newLog)? onEditLog;
  @override
  State<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends State<GrowthScreen> {
  late final logs = List<GrowthLog>.of(widget.logs);

  Future<void> addLog() async {
    GrowthLog? inserted;
    await showGrowthLogSheet(
      context,
      onSaved: (log, isNew) {
        setState(() {
          if (inserted == null) {
            logs.insert(0, log);
          } else {
            final i = logs.indexOf(inserted!);
            if (i >= 0) logs[i] = log;
          }
        });
        if (inserted == null) {
          widget.onAddLog?.call(log);
        } else {
          widget.onEditLog?.call(inserted!, log);
        }
        inserted = log;
      },
    );
  }

  Future<void> editLog(GrowthLog log) async {
    await showGrowthLogSheet(
      context,
      existing: log,
      onSaved: (edited, _) {
        setState(() {
          final i = logs.indexOf(log);
          if (i >= 0) logs[i] = edited;
        });
        widget.onEditLog?.call(log, edited);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              BackHeader(
                'Riwayat Pertumbuhan',
                subtitle: '${widget.plantName} · Blok ${widget.block}',
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    'Belum ada log pertumbuhan.',
                    style: TextStyle(color: AgroColors.textSecondary),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: ElevatedButton.icon(
                  onPressed: addLog,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Tambah Log Pertumbuhan'),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final maxH = logs.map((l) => l.heightCm).reduce((a, b) => a > b ? a : b);
    final chronological = logs.reversed.toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(
              'Riwayat Pertumbuhan',
              subtitle: '${widget.plantName} · Blok ${widget.block}',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pertumbuhan Tinggi',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+${(logs.first.heightCm - logs.last.heightCm).toStringAsFixed(0)} cm dalam 6 minggu',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AgroColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AgroColors.primaryContainer,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${logs.first.heightCm.toStringAsFixed(0)} cm',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AgroColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 104,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final log in chronological)
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        log.heightCm.toStringAsFixed(0),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AgroColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        width: 34,
                                        height: 14 + 62 * (log.heightCm / maxH),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AgroColors.secondary,
                                              AgroColors.primary,
                                            ],
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                          ),
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(8),
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        log.date.substring(0, 6),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AgroColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Linimasa Dokumentasi'),
                  const SizedBox(height: 10),
                  for (var i = 0; i < logs.length; i++)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? AgroColors.primary
                                      : Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AgroColors.primary,
                                    width: 2.4,
                                  ),
                                ),
                              ),
                              if (i < logs.length - 1)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: AgroColors.border,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AgroCard(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    PlantThumb(
                                      logs[i].photo,
                                      width: 62,
                                      height: 62,
                                      radius: 13,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  logs[i].date,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AgroColors
                                                      .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  '${logs[i].heightCm.toStringAsFixed(0)} cm',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AgroColors.primary,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                onPressed: () =>
                                                    editLog(logs[i]),
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                  color: AgroColors.primary,
                                                ),
                                                tooltip: 'Edit log pertumbuhan',
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            logs[i].note,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              height: 1.4,
                                              color: AgroColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: ElevatedButton.icon(
                onPressed: addLog,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Tambah Log Pertumbuhan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M09 · AI Identification ──────────────────────────────────────────────────
class AiCaptureScreen extends StatefulWidget {
  const AiCaptureScreen({
    super.key,
    this.onSavePlant,
    this.apiKey = '',
    this.aiSettings = const AiProviderSettings(),
    this.onIdentified,
    this.accessTokenProvider,
  });
  final ValueChanged<Plant>? onSavePlant;
  final String apiKey;
  final AiProviderSettings aiSettings;

  /// Penyedia access token sesi Supabase untuk mode Server AGROPS;
  /// default membaca sesi Supabase yang sedang aktif.
  final String? Function()? accessTokenProvider;

  /// Mode Supabase: catat hasil identifikasi ke ai_identifications.
  final void Function(
    String photo,
    List<AiCandidate> candidates,
    bool isDemo,
    String providerLabel,
    String careNotes,
  )?
  onIdentified;
  @override
  State<AiCaptureScreen> createState() => _AiCaptureScreenState();
}

class _AiCaptureScreenState extends State<AiCaptureScreen> {
  String? userPhoto;
  bool analyzing = false;
  String get photo => userPhoto ?? imgLeaf;
  String get effectiveKey =>
      widget.apiKey.trim().isNotEmpty ? widget.apiKey.trim() : plantNetEnvKey;
  bool get customMode => widget.aiSettings.mode == AiProviderMode.custom;
  bool get serverMode => widget.aiSettings.mode == AiProviderMode.server;
  bool get demoMode => switch (widget.aiSettings.mode) {
    AiProviderMode.custom => !widget.aiSettings.customReady,
    AiProviderMode.server => !widget.aiSettings.serverReady,
    AiProviderMode.plantnet => effectiveKey.isEmpty,
  };
  String get providerLabel => switch (widget.aiSettings.mode) {
    AiProviderMode.custom => 'Endpoint kustom · ${widget.aiSettings.model}',
    AiProviderMode.server =>
      'Server AGROPS · '
          '${agropsServerProviderLabel(widget.aiSettings.serverProvider)}'
          '${widget.aiSettings.serverModel.trim().isEmpty ? '' : ' · ${widget.aiSettings.serverModel.trim()}'}',
    AiProviderMode.plantnet => 'Pl@ntNet',
  };

  Future<void> pick(ImageSource source) async {
    final data = await pickPhotoData(context, source);
    if (data != null && mounted) setState(() => userPhoto = data);
  }

  Future<void> identify() async {
    if (userPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ambil atau pilih foto tanaman terlebih dahulu.'),
        ),
      );
      return;
    }
    setState(() => analyzing = true);
    try {
      final List<AiCandidate> candidates;
      var careNotes = '';
      var disclaimer = '';
      var resultLabel = providerLabel;
      if (demoMode) {
        candidates = demoCandidates;
      } else if (serverMode) {
        final result = await identifyWithAgropsServer(
          userPhoto!,
          widget.aiSettings,
          accessToken:
              widget.accessTokenProvider?.call() ??
              currentSupabaseAccessToken(),
        );
        candidates = result.candidates;
        resultLabel = result.providerLabel;
        disclaimer = result.disclaimer;
      } else if (customMode) {
        final result = await identifyWithCustomProvider(
          userPhoto!,
          widget.aiSettings,
        );
        candidates = result.candidates;
        careNotes = result.careNotes;
      } else {
        candidates = await identifyWithPlantNet(userPhoto!, effectiveKey);
      }
      if (!mounted) return;
      setState(() => analyzing = false);
      widget.onIdentified?.call(
        userPhoto!,
        candidates,
        demoMode,
        resultLabel,
        careNotes.isNotEmpty ? careNotes : disclaimer,
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AiResultScreen(
            photo: userPhoto!,
            candidates: candidates,
            isDemo: demoMode,
            providerLabel: resultLabel,
            careNotes: careNotes,
            disclaimer: disclaimer,
            onSavePlant: widget.onSavePlant,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => analyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Identifikasi gagal: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Identifikasi AI',
              subtitle: 'Kenali tanaman dari foto daun atau buah',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Stack(
                    children: [
                      PlantThumb(
                        photo,
                        width: double.infinity,
                        height: 348,
                        radius: 24,
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Stack(
                            children: [
                              for (final align in const [
                                Alignment.topLeft,
                                Alignment.topRight,
                                Alignment.bottomLeft,
                                Alignment.bottomRight,
                              ])
                                Align(
                                  alignment: align,
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: align.y < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        bottom: align.y > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        left: align.x < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                        right: align.x > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3.4,
                                              )
                                            : BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                              Center(
                                child: InkWell(
                                  onTap: () => pick(ImageSource.camera),
                                  borderRadius: BorderRadius.circular(99),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.45,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.center_focus_strong,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            userPhoto == null
                                                ? 'Ketuk untuk ambil foto tanaman'
                                                : 'Foto siap diidentifikasi · ketuk untuk ganti',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pick(ImageSource.camera),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AgroColors.aiDark,
                            side: const BorderSide(
                              color: AgroColors.ai,
                              width: 1.4,
                            ),
                          ),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 19,
                          ),
                          label: const Text('Kamera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => pick(ImageSource.gallery),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AgroColors.aiDark,
                            side: const BorderSide(
                              color: AgroColors.ai,
                              width: 1.4,
                            ),
                          ),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 19,
                          ),
                          label: const Text('Galeri'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AgroColors.aiContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          color: AgroColors.aiDark,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            demoMode
                                ? switch (widget.aiSettings.mode) {
                                    AiProviderMode.server => 'Mode demo: Base URL Server AGROPS belum diisi (Profil → Identifikasi AI → Server AGROPS: isi Base URL server, mis. http://192.168.1.10:8000, lalu Tes Koneksi), jadi hasil adalah contoh — bukan identifikasi nyata.',
                                    AiProviderMode.custom => 'Mode demo: endpoint kustom belum lengkap (Profil → Identifikasi AI: isi base URL, tes, lalu pilih model), jadi hasil adalah contoh — bukan identifikasi nyata.',
                                    AiProviderMode.plantnet => 'Mode demo: API key Pl@ntNet belum diisi (Profil → Identifikasi AI), jadi hasil adalah contoh — bukan identifikasi nyata. Foto yang kamu ambil tetap foto aslimu.',
                                  }
                                : serverMode
                                ? 'Terhubung ke $providerLabel (${normalizeAgropsServerBaseUrl(widget.aiSettings.serverBaseUrl)}). API key provider ada di server, bukan di HP ini. Tips: foto daun dari dekat dengan cahaya cukup, hindari bayangan dan latar ramai.'
                                : 'Terhubung ke $providerLabel. Tips: foto daun dari dekat dengan cahaya cukup, hindari bayangan dan latar ramai.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AgroColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: ElevatedButton.icon(
                onPressed: analyzing ? null : identify,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AgroColors.ai,
                  disabledBackgroundColor: AgroColors.aiContainer,
                ),
                icon: analyzing
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AgroColors.aiDark,
                        ),
                      )
                    : const Icon(Icons.auto_awesome, size: 20),
                label: Text(
                  analyzing ? 'Menganalisis…' : 'Identifikasi Tanaman',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AiResultScreen extends StatefulWidget {
  const AiResultScreen({
    super.key,
    this.photo = imgTomato,
    this.onSavePlant,
    this.candidates = demoCandidates,
    this.isDemo = true,
    this.providerLabel = 'Pl@ntNet',
    this.careNotes = '',
    this.disclaimer = '',
  });
  final String photo;
  final ValueChanged<Plant>? onSavePlant;
  final List<AiCandidate> candidates;
  final bool isDemo;
  final String providerLabel;
  final String careNotes;

  /// Disclaimer dari Server AGROPS (bila mode server), ditampilkan apa
  /// adanya di kotak peringatan hasil.
  final String disclaimer;

  @override
  State<AiResultScreen> createState() => _AiResultScreenState();
}

class _AiResultScreenState extends State<AiResultScreen> {
  int selected = 0;
  bool saving = false;
  AiCandidate get candidate => widget.candidates[selected];
  String get photo => widget.photo;
  ValueChanged<Plant>? get onSavePlant => widget.onSavePlant;

  Future<void> saveToPlants(BuildContext context) async {
    if (saving) return;
    setState(() => saving = true);
    final result = await Navigator.push<Plant>(
      context,
      MaterialPageRoute(
        builder: (_) => PlantFormScreen(
          fromAi: true,
          initial: Plant(
            id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
            name: candidate.name,
            latin: candidate.latin,
            block: 'A',
            plantedAt: formatTanggalId(DateTime.now()),
            status: PlantStatus.sehat,
            photo: photo,
            qty: 24,
            notes:
                'Identifikasi awal ${widget.isDemo ? '(mode demo) ' : '${widget.providerLabel} '}'
                'skor ${(candidate.score * 100).toStringAsFixed(0)}% — verifikasi kembali. '
                '${widget.careNotes.isNotEmpty ? widget.careNotes : 'Perawatan awal umum: cek kelembapan media sebelum menyiram, beri cahaya cukup, pantau suhu & kelembapan greenhouse.'}',
          ),
        ),
      ),
    );
    if (result != null && context.mounted) {
      onSavePlant?.call(result);
      Navigator.popUntil(context, (r) => r.isFirst);
    } else if (mounted) {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Hasil Identifikasi',
              subtitle: 'Dianalisis dari foto yang kamu unggah',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Stack(
                    children: [
                      PlantThumb(
                        photo,
                        width: double.infinity,
                        height: 196,
                        radius: 22,
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AgroColors.ai,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.isDemo
                                    ? 'Demo · contoh 94%'
                                    : 'Skor ${(candidate.score * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AgroColors.warningContainer,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AgroColors.warning.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AgroColors.warning,
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.isDemo
                                ? 'Mode demo — hasil contoh, bukan AI nyata. Hasil Identifikasi AI — Harap verifikasi kembali.'
                                : widget.disclaimer.isNotEmpty
                                ? '${widget.providerLabel} — ${widget.disclaimer}'
                                : 'Hasil Identifikasi AI (${widget.providerLabel}) — Harap verifikasi kembali.',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    candidate.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    candidate.latin,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                      color: AgroColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionHeader('Jadwal Otomatis Sejak Scan'),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final plan = generateAutoTasks(
                        plantId: 'pratinjau-scan',
                        plantName: candidate.name,
                        latin: candidate.latin,
                        block: 'A',
                        status: PlantStatus.sehat,
                        plantedAt: DateTime.now(),
                        from: DateTime.now(),
                        idFactory: () => 'pratinjau-scan',
                      );
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AgroColors.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AgroColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_fix_high_outlined,
                              color: AgroColors.primary,
                              size: 22,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${plantCategoryOf(candidate.name, candidate.latin).label} · '
                                    'langsung dibuat saat disimpan',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w800,
                                      color: AgroColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${autoScheduleSummary(plan)} '
                                    'Bisa diedit atau ditambah kapan saja di tab Jadwal.',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      height: 1.45,
                                      color: AgroColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const SectionHeader('Kandidat Identifikasi'),
                  const SizedBox(height: 8),
                  for (var i = 0; i < widget.candidates.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AgroCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        onTap: () => setState(() => selected = i),
                        child: Row(
                          children: [
                            Icon(
                              selected == i
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: AgroColors.ai,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.candidates[i].name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  Text(
                                    widget.candidates[i].latin,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: AgroColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${(widget.candidates[i].score * 100).toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AgroColors.aiDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const SectionHeader('Rekomendasi Perawatan Awal'),
                  const SizedBox(height: 10),
                  if (widget.careNotes.isNotEmpty) ...[
                    AgroCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.eco_outlined,
                            color: AgroColors.aiDark,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.careNotes,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      _rec(
                        context,
                        Icons.water_drop_outlined,
                        'Penyiraman',
                        'Cek kelembapan media dulu',
                      ),
                      const SizedBox(width: 10),
                      _rec(
                        context,
                        Icons.wb_sunny_outlined,
                        'Cahaya',
                        'Cahaya cukup, hindari terik berlebih',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _rec(
                        context,
                        Icons.thermostat_outlined,
                        'Suhu',
                        'Pantau suhu greenhouse',
                      ),
                      const SizedBox(width: 10),
                      _rec(
                        context,
                        Icons.opacity_outlined,
                        'Kelembapan',
                        'Pantau kelembapan greenhouse',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tips Perawatan',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        for (final tip in const [
                          'Verifikasi spesies sebelum menentukan dosis pupuk.',
                          'Dokumentasikan foto tiap minggu di tab Galeri.',
                          'Catat tinggi berkala di Riwayat Pertumbuhan.',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: AgroColors.ai,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    tip,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: saving ? null : () => saveToPlants(context),
                    icon: const Icon(Icons.save_outlined, size: 20),
                    label: const Text('Simpan ke Data Tanaman'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AgroColors.aiDark,
                      side: const BorderSide(color: AgroColors.ai, width: 1.4),
                    ),
                    icon: const Icon(Icons.refresh, size: 19),
                    label: const Text('Scan Ulang'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rec(BuildContext context, IconData icon, String label, String value) {
    return Expanded(
      child: AgroCard(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AgroColors.aiDark, size: 20),
            const SizedBox(height: 7),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AgroColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AgroColors.textPrimary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── M10 · Profile & Settings ─────────────────────────────────────────────────
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.onLogout,
    this.userName = 'Ayyasy',
    this.userEmail = 'ayyasy@agrops.id',
    this.notifEnabled = true,
    this.onNotifChanged,
    this.apiKey = '',
    this.onApiKeyChanged,
    this.aiSettings = const AiProviderSettings(),
    this.onAiSettingsChanged,
    this.lat,
    this.lng,
    this.placeName,
    this.locationMessage = 'Lokasi belum diatur',
    this.onRefreshLocation,
    this.onSetManualLocation,
    this.onSaveGreenhouseName,
    this.onSaveUserName,
    this.cloudMode = false,
    this.greenhouseName = 'Greenhouse Saya',
    this.greenhouseId = '',
    this.userId = '',
    this.memberRole = '',
    this.syncStatusText = '',
    this.onJoinGreenhouse,
    this.onAddMember,
    this.onSyncNow,
    this.accessTokenProvider,
  });
  final VoidCallback? onLogout;
  final String userName, userEmail, apiKey, locationMessage;
  final bool notifEnabled;
  final ValueChanged<bool>? onNotifChanged;
  final ValueChanged<String>? onApiKeyChanged;
  final AiProviderSettings aiSettings;
  final ValueChanged<AiProviderSettings>? onAiSettingsChanged;
  final double? lat, lng;
  final String? placeName;
  final Future<void> Function()? onRefreshLocation;
  final Future<void> Function(double lat, double lng)? onSetManualLocation;

  /// Simpan nama greenhouse; kembalikan pesan hasil (null = sukses diam).
  final Future<String?> Function(String name)? onSaveGreenhouseName;
  final Future<String?> Function(String name)? onSaveUserName;

  /// Mode Supabase: info greenhouse aktif + gabung/tambah anggota.
  final bool cloudMode;
  final String greenhouseName, greenhouseId, userId, memberRole;
  final String syncStatusText;
  final Future<String?> Function(String greenhouseId)? onJoinGreenhouse;
  final Future<String?> Function(String userId)? onAddMember;
  final Future<void> Function()? onSyncNow;

  /// Penyedia access token sesi Supabase untuk Tes Koneksi Server
  /// AGROPS; default membaca sesi Supabase yang sedang aktif.
  final String? Function()? accessTokenProvider;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late bool notif = widget.notifEnabled;
  late final apiKeyCtrl = TextEditingController(text: widget.apiKey);
  late AiProviderMode aiMode = widget.aiSettings.mode;
  late final baseUrlCtrl = TextEditingController(
    text: widget.aiSettings.baseUrl,
  );
  late final customKeyCtrl = TextEditingController(
    text: widget.aiSettings.customApiKey,
  );
  late final modelCtrl = TextEditingController(text: widget.aiSettings.model);
  late final serverBaseUrlCtrl = TextEditingController(
    text: widget.aiSettings.serverBaseUrl,
  );
  late String serverProvider = widget.aiSettings.serverProvider;
  late final serverModelCtrl = TextEditingController(
    text: widget.aiSettings.serverModel,
  );
  final modelSearchCtrl = TextEditingController();
  bool testingModels = false;
  bool testingServer = false;
  List<String> availableModels = [];
  List<String> serverModels = [];
  AgropsServerStatus? serverStatus;
  String? aiMessage;
  bool aiMessageError = false;
  final joinCtrl = TextEditingController();
  final addMemberCtrl = TextEditingController();
  bool refreshingGps = false;
  bool cloudBusy = false;
  String? cloudMessage;
  late final greenhouseNameCtrl = TextEditingController(
    text: widget.greenhouseName,
  );
  String? greenhouseMessage;
  bool savingGreenhouse = false;
  late String savedGreenhouseName = widget.greenhouseName;
  late String savedApiKey = widget.apiKey;
  late AiProviderSettings savedAiSettings = widget.aiSettings;
  final greenhouseFocus = FocusNode();

  bool get greenhouseDirty =>
      greenhouseNameCtrl.text.trim() != savedGreenhouseName;
  bool get apiKeyDirty => apiKeyCtrl.text.trim() != savedApiKey;
  bool get aiSettingsDirty =>
      aiMode != savedAiSettings.mode ||
      baseUrlCtrl.text.trim() != savedAiSettings.baseUrl ||
      customKeyCtrl.text.trim() != savedAiSettings.customApiKey ||
      modelCtrl.text.trim() != savedAiSettings.model ||
      serverBaseUrlCtrl.text.trim() != savedAiSettings.serverBaseUrl ||
      serverProvider != savedAiSettings.serverProvider ||
      serverModelCtrl.text.trim() != savedAiSettings.serverModel;

  @override
  void didUpdateWidget(ProfileScreen old) {
    super.didUpdateWidget(old);
    if (old.greenhouseName != widget.greenhouseName &&
        greenhouseNameCtrl.text == old.greenhouseName) {
      greenhouseNameCtrl.text = widget.greenhouseName;
      savedGreenhouseName = widget.greenhouseName;
    }
  }

  Future<void> _saveGreenhouseName() async {
    final name = greenhouseNameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => greenhouseMessage = 'Nama greenhouse tidak boleh kosong.');
      return;
    }
    setState(() {
      savingGreenhouse = true;
      greenhouseMessage = null;
    });
    final result = await widget.onSaveGreenhouseName?.call(name);
    if (!mounted) return;
    setState(() {
      savingGreenhouse = false;
      savedGreenhouseName = name;
      greenhouseMessage = result ?? 'Nama greenhouse tersimpan.';
    });
  }

  Future<void> _editUserName() async {
    final ctrl = TextEditingController(text: widget.userName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Edit Nama Pengguna'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            onChanged: (_) => setLocal(() {}),
            decoration: const InputDecoration(
              labelText: 'Nama',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            if (ctrl.text.trim() == widget.userName)
              const SavedIndicator()
            else
              ElevatedButton(
                onPressed: ctrl.text.trim().isEmpty
                    ? null
                    : () => Navigator.pop(ctx, ctrl.text.trim()),
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('Simpan'),
              ),
          ],
        ),
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final result = await widget.onSaveUserName?.call(name);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result ?? 'Nama pengguna tersimpan.')),
      );
    }
  }

  Future<void> _isiManual() async {
    final result = await showManualLocationDialog(
      context,
      initialLat: widget.lat,
      initialLng: widget.lng,
    );
    if (result != null) {
      await widget.onSetManualLocation?.call(result.$1, result.$2);
    }
  }

  Widget _greenhouseCard() {
    final hasLoc = widget.lat != null && widget.lng != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const SectionHeader('Greenhouse'),
        const SizedBox(height: 8),
        AgroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: greenhouseNameCtrl,
                focusNode: greenhouseFocus,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Nama greenhouse',
                  hintText: 'cth. Greenhouse Melati',
                  prefixIcon: const Icon(Icons.home_work_outlined),
                  suffixIcon: IconButton(
                    onPressed: () {
                      greenhouseFocus.requestFocus();
                      greenhouseNameCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: greenhouseNameCtrl.text.length,
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    tooltip: 'Edit nama greenhouse',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SaveButtonOrSaved(
                dirty: greenhouseDirty,
                saving: savingGreenhouse,
                enabled: greenhouseNameCtrl.text.trim().isNotEmpty,
                label: 'Simpan Nama Greenhouse',
                onPressed: _saveGreenhouseName,
              ),
              const Divider(height: 30, color: AgroColors.border),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasLoc
                        ? Icons.location_on_outlined
                        : Icons.location_off_outlined,
                    color: AgroColors.primary,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lokasi GPS Greenhouse',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasLoc
                              ? '${widget.placeName == null ? '' : '${widget.placeName} · '}'
                                    '${formatCoord(widget.lat!, widget.lng!)}\n${widget.locationMessage}'
                              : 'Lokasi belum diatur. Cuaca belum dapat '
                                    'ditampilkan. ${widget.locationMessage}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: refreshingGps
                          ? null
                          : () async {
                              setState(() => refreshingGps = true);
                              await widget.onRefreshLocation?.call();
                              if (mounted) {
                                setState(() => refreshingGps = false);
                              }
                            },
                      icon: refreshingGps
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                              ),
                            )
                          : const Icon(Icons.gps_fixed, size: 18),
                      label: const Text(
                        'Ambil GPS',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isiManual,
                      icon: const Icon(
                        Icons.edit_location_alt_outlined,
                        size: 18,
                      ),
                      label: const Text('Isi Manual'),
                    ),
                  ),
                ],
              ),
              if (greenhouseMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  greenhouseMessage!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AgroColors.primaryDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _cloudAction(
    Future<String?> Function(String value)? action,
    String value,
  ) async {
    if (action == null || value.trim().isEmpty) return;
    setState(() {
      cloudBusy = true;
      cloudMessage = null;
    });
    final result = await action(value.trim());
    if (!mounted) return;
    setState(() {
      cloudBusy = false;
      cloudMessage = result;
    });
  }

  Widget _idRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AgroColors.textSecondary,
                ),
              ),
              SelectableText(
                value.isEmpty ? '—' : value,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: value.isEmpty
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: value));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('$label disalin.')));
                },
          icon: const Icon(Icons.copy_outlined, size: 18),
          tooltip: 'Salin $label',
        ),
      ],
    );
  }

  Widget _cloudCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const SectionHeader('Greenhouse & Sinkronisasi'),
        const SizedBox(height: 8),
        AgroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.cloud_done_outlined,
                    color: AgroColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.greenhouseName.isEmpty
                          ? 'Greenhouse'
                          : widget.greenhouseName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (widget.memberRole.isNotEmpty)
                    Text(
                      widget.memberRole,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AgroColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.syncStatusText,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              _idRow('ID Greenhouse', widget.greenhouseId),
              const SizedBox(height: 6),
              _idRow('ID Pengguna saya', widget.userId),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: cloudBusy
                    ? null
                    : () async {
                        setState(() => cloudBusy = true);
                        await widget.onSyncNow?.call();
                        if (mounted) setState(() => cloudBusy = false);
                      },
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Sinkronkan Sekarang'),
              ),
              const Divider(height: 28, color: AgroColors.border),
              const Text(
                'Gabung greenhouse lain',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Masukkan ID greenhouse dari owner. Bila ditolak server, '
                'minta owner menambahkan ID Pengguna kamu di bawah ini.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: joinCtrl,
                decoration: const InputDecoration(
                  hintText: 'ID greenhouse (UUID)',
                  prefixIcon: Icon(Icons.group_add_outlined),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: cloudBusy
                    ? null
                    : () =>
                          _cloudAction(widget.onJoinGreenhouse, joinCtrl.text),
                child: const Text('Gabung Greenhouse'),
              ),
              if (widget.memberRole == 'owner') ...[
                const Divider(height: 28, color: AgroColors.border),
                const Text(
                  'Tambah anggota (owner)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Staf mendaftar dulu, lalu kirim ID Pengguna dari '
                  'Profil mereka untuk ditambahkan sebagai staff.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: addMemberCtrl,
                  decoration: const InputDecoration(
                    hintText: 'ID Pengguna staf (UUID)',
                    prefixIcon: Icon(Icons.person_add_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: cloudBusy
                      ? null
                      : () => _cloudAction(
                          widget.onAddMember,
                          addMemberCtrl.text,
                        ),
                  child: const Text('Tambah sebagai Staff'),
                ),
              ],
              if (cloudMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  cloudMessage!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AgroColors.primaryDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  AiProviderSettings _currentAiSettings() => AiProviderSettings(
    mode: aiMode,
    baseUrl: baseUrlCtrl.text.trim(),
    customApiKey: customKeyCtrl.text.trim(),
    model: modelCtrl.text.trim(),
    serverBaseUrl: serverBaseUrlCtrl.text.trim(),
    serverProvider: serverProvider,
    serverModel: serverModelCtrl.text.trim(),
  );

  void _saveAiSettings(String message) {
    final settings = _currentAiSettings();
    widget.onAiSettingsChanged?.call(settings);
    setState(() {
      savedAiSettings = settings;
      aiMessage = message;
      aiMessageError = false;
    });
  }

  Future<void> _testModels() async {
    setState(() {
      testingModels = true;
      aiMessage = null;
    });
    try {
      final models = await fetchProviderModels(
        baseUrlCtrl.text,
        customKeyCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        testingModels = false;
        availableModels = models;
        aiMessage =
            'Terhubung. ${models.length} model tersedia — pilih satu di bawah, '
            'atau ketik nama model manual.';
        aiMessageError = false;
      });
      // Belum disimpan: user menekan Simpan Pengaturan AI.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        testingModels = false;
        aiMessage = e.toString().replaceAll('Exception: ', '');
        aiMessageError = true;
      });
    }
  }

  Future<void> _testServer() async {
    final token =
        widget.accessTokenProvider?.call() ?? currentSupabaseAccessToken();
    setState(() {
      testingServer = true;
      aiMessage = null;
    });
    try {
      final conn = await testAgropsServerConnection(
        serverBaseUrlCtrl.text,
        accessToken: token,
      );
      if (!mounted) return;
      setState(() {
        testingServer = false;
        serverStatus = conn.status;
        serverModels = conn.models;
        aiMessage = [
          'Terhubung ke Server AGROPS '
              '(${normalizeAgropsServerBaseUrl(serverBaseUrlCtrl.text)}).',
          if (conn.models.isNotEmpty)
            '${conn.models.length} model tersedia di dropdown di bawah.',
          if (conn.modelsError != null) conn.modelsError!,
          if (token == null && !conn.status.anonymousDev)
            'Kamu belum login Supabase: status terbaca, tetapi '
                'identifikasi bisa ditolak server (401) sampai kamu login '
                'atau server mengaktifkan mode dev anonim.',
          if (aiSettingsDirty)
            'Tekan Simpan Pengaturan AI agar mode server dipakai.',
        ].join(' ');
        aiMessageError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        testingServer = false;
        serverStatus = null;
        serverModels = [];
        aiMessage = e.toString().replaceAll('Exception: ', '');
        aiMessageError = true;
      });
    }
  }

  Widget _aiCard() {
    final query = modelSearchCtrl.text.trim().toLowerCase();
    final shownModels = query.isEmpty
        ? availableModels
        : availableModels
              .where((m) => m.toLowerCase().contains(query))
              .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<AiProviderMode>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            textStyle: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            visualDensity: VisualDensity.compact,
          ),
          segments: const [
            ButtonSegment(
              value: AiProviderMode.plantnet,
              label: Text('Pl@ntNet', maxLines: 2, textAlign: TextAlign.center),
            ),
            ButtonSegment(
              value: AiProviderMode.custom,
              label: Text(
                'Endpoint Kustom',
                maxLines: 2,
                textAlign: TextAlign.center,
              ),
            ),
            ButtonSegment(
              value: AiProviderMode.server,
              label: Text(
                'Server AGROPS',
                maxLines: 2,
                textAlign: TextAlign.center,
              ),
            ),
          ],
          selected: {aiMode},
          onSelectionChanged: (sel) => setState(() {
            aiMode = sel.first;
            aiMessage = null;
          }),
        ),
        const SizedBox(height: 14),
        if (aiMode == AiProviderMode.plantnet) ...[
          TextField(
            controller: apiKeyCtrl,
            obscureText: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'API Key Pl@ntNet',
              hintText: 'Tempel API key dari my.plantnet.org',
              prefixIcon: Icon(Icons.key_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            apiKeyCtrl.text.trim().isEmpty && plantNetEnvKey.isEmpty
                ? 'Belum ada key — identifikasi berjalan dalam mode demo berlabel. '
                      'Daftar gratis di my.plantnet.org.'
                : 'Key tersimpan lokal di perangkat ini. Identifikasi memakai Pl@ntNet sungguhan.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          SaveButtonOrSaved(
            dirty: apiKeyDirty || aiSettingsDirty,
            label: 'Simpan API Key',
            onPressed: () {
              widget.onApiKeyChanged?.call(apiKeyCtrl.text.trim());
              setState(() => savedApiKey = apiKeyCtrl.text.trim());
              _saveAiSettings('API key Pl@ntNet tersimpan lokal.');
            },
          ),
        ] else if (aiMode == AiProviderMode.custom) ...[
          TextField(
            controller: baseUrlCtrl,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Base URL endpoint',
              hintText: 'https://api.openai.com/v1',
              helperText:
                  'Provider kompatibel OpenAI mana pun: OpenAI, OpenRouter, '
                  'Groq, Ollama/LM Studio lokal, dll.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.link_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: customKeyCtrl,
            onChanged: (_) => setState(() {}),
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'API Key (opsional)',
              hintText: 'Kosongkan untuk endpoint lokal tanpa auth',
              prefixIcon: Icon(Icons.key_outlined),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: testingModels ? null : _testModels,
            icon: testingModels
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.network_check_outlined, size: 18),
            label: Text(
              testingModels
                  ? 'Menghubungi endpoint…'
                  : 'Tes & Ambil Daftar Model',
            ),
          ),
          if (availableModels.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (availableModels.length > 8) ...[
              TextField(
                controller: modelSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Cari model…',
                  prefixIcon: Icon(Icons.search, size: 19),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Container(
              constraints: const BoxConstraints(maxHeight: 240),
              decoration: BoxDecoration(
                border: Border.all(color: AgroColors.border),
                borderRadius: BorderRadius.circular(18),
              ),
              child: shownModels.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Tidak ada model yang cocok dengan pencarian.',
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: shownModels.length,
                      itemBuilder: (_, i) {
                        final m = shownModels[i];
                        final selected = modelCtrl.text.trim() == m;
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 19,
                            color: selected
                                ? AgroColors.aiDark
                                : AgroColors.textSecondary,
                          ),
                          title: Text(
                            m,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          onTap: () => setState(() {
                            modelCtrl.text = m;
                            aiMessage =
                                'Model $m dipilih — tekan Simpan '
                                'Pengaturan AI. Pastikan model mendukung '
                                'gambar (vision).';
                            aiMessageError = false;
                          }),
                        );
                      },
                    ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: modelCtrl,
            onChanged: (_) => setState(() {}),
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Model',
              hintText: 'Pilih dari daftar di atas atau ketik manual',
              prefixIcon: Icon(Icons.smart_toy_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Model harus mendukung gambar (vision) untuk identifikasi foto. '
            'Pengaturan dan API key hanya tersimpan lokal di perangkat ini, '
            'tidak disinkronkan ke Supabase.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          SaveButtonOrSaved(
            dirty: aiSettingsDirty,
            label: 'Simpan Pengaturan AI',
            onPressed: () =>
                _saveAiSettings('Pengaturan endpoint kustom tersimpan lokal.'),
          ),
        ] else ...[
          TextField(
            controller: serverBaseUrlCtrl,
            onChanged: (_) => setState(() {
              // Status/model lama tidak berlaku untuk alamat baru.
              serverStatus = null;
              serverModels = [];
            }),
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Base URL server',
              hintText: 'http://192.168.1.10:8000',
              helperText:
                  'Alamat Server AGROPS (FastAPI), tanpa /v1. '
                  'Server lokal: satu jaringan dengan HP.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.dns_outlined),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: testingServer ? null : _testServer,
            icon: testingServer
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.network_check_outlined, size: 18),
            label: Text(testingServer ? 'Menghubungi server…' : 'Tes Koneksi'),
          ),
          if (serverStatus != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AgroColors.aiContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.cloud_done_outlined,
                        size: 19,
                        color: AgroColors.aiDark,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Status Server AGROPS',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final line in serverStatus!.summaryLines)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• $line',
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AgroColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Provider di server',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final provider in agropsServerProviders)
                ChoiceChip(
                  label: Text(
                    agropsServerProviderLabel(provider),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: serverProvider == provider
                          ? Colors.white
                          : AgroColors.textSecondary,
                    ),
                  ),
                  selected: serverProvider == provider,
                  onSelected: (_) => setState(() => serverProvider = provider),
                ),
            ],
          ),
          if (serverModels.isNotEmpty) ...[
            const SizedBox(height: 14),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Model dari server',
                prefixIcon: Icon(Icons.smart_toy_outlined),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: serverModels.contains(serverModelCtrl.text.trim())
                      ? serverModelCtrl.text.trim()
                      : '',
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text(
                        'Model default server',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final m in serverModels)
                      DropdownMenuItem(
                        value: m,
                        child: Text(
                          m,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    serverModelCtrl.text = v ?? '';
                  }),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: serverModelCtrl,
            onChanged: (_) => setState(() {}),
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Model server (opsional)',
              hintText: 'Kosongkan untuk model default server',
              helperText:
                  'Dropdown setelah Tes Koneksi / ketik manual. '
                  'Khusus OpenAI-compatible.',
              helperMaxLines: 2,
              prefixIcon: Icon(Icons.smart_toy_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'API key provider disimpan di server, bukan di HP ini. HP '
            'hanya menyimpan Base URL, pilihan provider, dan model; '
            'token login Supabase dikirim sebagai Bearer bila kamu login. '
            'Tanpa login, server bisa menolak (401) kecuali mode dev '
            'anonim aktif di server.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          SaveButtonOrSaved(
            dirty: aiSettingsDirty,
            label: 'Simpan Pengaturan AI',
            onPressed: () => _saveAiSettings(
              'Pengaturan Server AGROPS tersimpan lokal (tanpa API key).',
            ),
          ),
        ],
        if (aiMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            aiMessage!,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: aiMessageError ? AgroColors.error : AgroColors.primaryDark,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Text('Profil', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AgroColors.primaryDark, AgroColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.userName.isEmpty
                        ? 'A'
                        : widget.userName[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AgroColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.userName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      const Text(
                        'Staff Operasional Greenhouse',
                        style: TextStyle(fontSize: 13, color: Colors.white),
                      ),
                      Text(
                        widget.userEmail,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editUserName,
                  tooltip: 'Edit nama pengguna',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
              ],
            ),
          ),
          _greenhouseCard(),
          if (widget.cloudMode) _cloudCard(),
          const SizedBox(height: 20),
          const SectionHeader('Pengaturan'),
          const SizedBox(height: 8),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _row(
                  Icons.notifications_outlined,
                  'Notifikasi Pengingat',
                  'Pengingat jadwal perawatan',
                  trailing: Switch(
                    value: notif,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AgroColors.primary,
                    onChanged: (v) {
                      setState(() => notif = v);
                      widget.onNotifChanged?.call(v);
                    },
                  ),
                ),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.language_outlined,
                  'Bahasa',
                  'Bahasa Indonesia (bahasa aplikasi saat ini)',
                ),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.palette_outlined,
                  'Tema',
                  'Terang · Material 3 (tetap)',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Identifikasi AI'),
          const SizedBox(height: 8),
          AgroCard(child: _aiCard()),
          const SizedBox(height: 20),
          const SectionHeader('Tentang'),
          const SizedBox(height: 8),
          AgroCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _row(Icons.info_outline, 'Versi Aplikasi', 'Agrops v1.0.0'),
                const Divider(height: 1, color: AgroColors.border),
                _row(
                  Icons.help_outline,
                  'Bantuan',
                  'Panduan staf greenhouse',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AgroColors.textSecondary,
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: const Text('Panduan Staf Greenhouse'),
                      content: const Text(
                        '1. Atur nama & lokasi greenhouse di Profil agar cuaca '
                        'sesuai tempatmu.\n'
                        '2. Cek jadwal hari ini di Beranda, centang yang selesai.\n'
                        '3. Foto tanaman untuk identifikasi AI, lalu verifikasi '
                        'hasilnya sebelum menyimpan.\n'
                        '4. Dokumentasikan pertumbuhan di tab Galeri & Riwayat '
                        'pada detail tanaman.',
                        style: TextStyle(fontSize: 13.5, height: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: widget.onLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AgroColors.error,
              side: const BorderSide(color: AgroColors.error, width: 1.4),
            ),
            icon: const Icon(Icons.logout, size: 19),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _row(
    IconData icon,
    String title,
    String subtitle, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          // Ikon informasional polos, tanpa kotak menyerupai tombol.
          Icon(icon, color: AgroColors.primary, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AgroColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AgroColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: content,
    );
  }
}

// ── M01 · Design System ──────────────────────────────────────────────────────
class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const swatches = [
      ('Primary', AgroColors.primary, '#1B6B46'),
      ('Secondary', AgroColors.secondary, '#2F9E66'),
      ('AI Accent', AgroColors.ai, '#0E9F9F'),
      ('Container', AgroColors.primaryContainer, '#E6F4EC'),
      ('Background', AgroColors.background, '#F5F7F6'),
      ('Warning', AgroColors.warning, '#D97706'),
      ('Error', AgroColors.error, '#DC2626'),
      ('Text', AgroColors.textPrimary, '#121F18'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackHeader(
              'Design System',
              subtitle: 'M01 · Material 3 · Plus Jakarta Sans',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  const SectionHeader('Warna'),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: swatches.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.82,
                        ),
                    itemBuilder: (_, i) {
                      final (name, color, hex) = swatches[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AgroColors.border),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AgroColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            hex,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AgroColors.textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Tipografi'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Display · 32/800',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Headline · 24/800',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Title · 16/700 — Judul kartu & section',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AgroColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Body · 14/400 — Teks isi untuk catatan perawatan tanaman greenhouse.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Tombol'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Contoh tombol primer ditekan.'),
                      ),
                    ),
                    child: const Text('Tombol Primer'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ScaffoldMessenger.of(context)
                              .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Contoh tombol sekunder ditekan.',
                                  ),
                                ),
                              ),
                          child: const Text('Sekunder'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => ScaffoldMessenger.of(context)
                              .showSnackBar(
                                const SnackBar(
                                  content: Text('Contoh tombol AI ditekan.'),
                                ),
                              ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AgroColors.ai,
                          ),
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: const Text('AI Teal'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const ElevatedButton(
                    onPressed: null,
                    child: Text('Disabled'),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Badge, Chip & Input'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(PlantStatus.sehat),
                            StatusBadge(PlantStatus.perhatian),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const TextField(
                          decoration: InputDecoration(
                            hintText: 'Text input',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: 'email-tidak-valid',
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            errorText: 'Format email tidak valid.',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Empty & Error State'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _stateCard(
                          Icons.inbox_outlined,
                          'Belum ada data',
                          AgroColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _stateCard(
                          Icons.cloud_off_outlined,
                          'Koneksi bermasalah',
                          AgroColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Ikonografi'),
                  const SizedBox(height: 8),
                  AgroCard(
                    child: Wrap(
                      spacing: 18,
                      runSpacing: 14,
                      children: [
                        for (final icon in const [
                          Icons.home_outlined,
                          Icons.eco_outlined,
                          Icons.calendar_month_outlined,
                          Icons.water_drop_outlined,
                          Icons.auto_awesome,
                          Icons.my_location,
                          Icons.photo_camera_outlined,
                          Icons.notifications_outlined,
                          Icons.person_outline,
                          Icons.timeline,
                        ])
                          Icon(icon, color: AgroColors.primary, size: 25),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stateCard(IconData icon, String label, Color color) => AgroCard(
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
    child: Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 9),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AgroColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

// ── Root & integrasi antar-modul ─────────────────────────────────────────────
class AgropsApp extends StatefulWidget {
  const AgropsApp({super.key});
  @override
  State<AgropsApp> createState() => _AgropsAppState();
}

class _AgropsAppState extends State<AgropsApp> {
  List<Plant> plants = samplePlants();
  List<CareTask> tasks = sampleTasks();
  Map<String, List<GrowthLog>> growth = {
    'p1': List<GrowthLog>.of(sampleGrowth),
  };
  final navKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  bool loggedIn = false;
  bool loaded = false;
  int tab = 0;
  String plantFilter = 'Semua';
  bool notifEnabled = true;
  String apiKey = '';
  AiProviderSettings aiSettings = const AiProviderSettings();
  String accountName = 'Ayyasy';
  String accountEmail = 'ayyasy@agrops.id';
  String? accountPassHash;

  /// Koordinat greenhouse aktif; null = lokasi belum diatur.
  double? greenhouseLat;
  double? greenhouseLng;
  String? placeName;
  String locationSource = 'belum'; // 'gps' | 'manual' | 'tersimpan' | 'belum'
  String locationMessage =
      'Ambil dari GPS atau isi koordinat manual di Profil.';
  String localGreenhouseName = 'Greenhouse Saya';

  String get activeGreenhouseName => cloudMode && greenhouseName.isNotEmpty
      ? greenhouseName
      : localGreenhouseName;

  static const _storeKey = 'agrops_v1_state';

  @override
  void initState() {
    super.initState();
    loadState();
  }

  String hashPassword(String pw) {
    var h = 5381;
    for (final c in pw.codeUnits) {
      h = ((h << 5) + h + c) & 0x7fffffff;
    }
    return 'h$h';
  }

  // ── Mode Supabase ──────────────────────────────────────────────────────────
  // Data lokal (agrops_v1_state) tidak pernah ditimpa mode cloud: cache
  // cloud disimpan di kunci terpisah per pengguna, dan data contoh/lokal
  // tidak diimpor otomatis ke greenhouse sungguhan (greenhouse baru
  // mulai kosong). Lihat docs/SUPABASE_NOTES.md.
  String? cloudUserId;
  String? greenhouseId;
  String greenhouseName = '';
  String memberRole = '';
  bool syncing = false;
  bool syncDirty = false;
  String? syncError;
  DateTime? lastSyncAt;
  List<Map<String, dynamic>> pendingDeletes = [];
  StreamSubscription<AuthState>? _authSub;

  bool get cloudMode =>
      supabaseConfigured && cloudUserId != null && greenhouseId != null;

  String get syncStatusText {
    if (syncing) return 'Menyinkronkan ke Supabase…';
    if (syncError != null) return syncError!;
    if (lastSyncAt != null) {
      final t = lastSyncAt!;
      final hh = t.hour.toString().padLeft(2, '0');
      final mm = t.minute.toString().padLeft(2, '0');
      return 'Tersinkron ke Supabase · terakhir $hh.$mm';
    }
    return 'Terhubung ke Supabase.';
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _initCloudSession() async {
    if (!supabaseConfigured) return;
    _authSub = supa.auth.onAuthStateChange.listen((state) {
      final user = state.session?.user;
      if (user != null && user.id != cloudUserId) {
        enterCloud(user);
      } else if (user == null && cloudUserId != null) {
        exitCloud();
      }
    });
    final user = supa.auth.currentSession?.user;
    if (user != null) await enterCloud(user);
  }

  /// Masuk mode cloud: profil, keanggotaan greenhouse (bootstrap bila
  /// belum punya), lalu tarik data. Kegagalan jaringan memakai cache
  /// terakhir dan menampilkan status error, bukan data contoh.
  Future<void> enterCloud(User user, {String? displayName}) async {
    cloudUserId = user.id;
    accountEmail = user.email ?? accountEmail;
    final metaName =
        displayName ??
        (user.userMetadata?['display_name'] as String?) ??
        accountName;
    if (metaName.isNotEmpty) accountName = metaName;
    await _loadCloudCache();
    if (mounted) {
      setState(() => loggedIn = true);
    }
    try {
      await supa.from('profiles').upsert({
        'id': user.id,
        'display_name': accountName,
      });
      final memberships = await supa
          .from('greenhouse_members')
          .select('greenhouse_id, role, created_at')
          .eq('user_id', user.id)
          .order('created_at');
      if (memberships.isEmpty) {
        await _bootstrapGreenhouse(user.id);
      } else {
        final prefs = await SharedPreferences.getInstance();
        final active = prefs.getString('agrops_active_greenhouse');
        final chosen = memberships.firstWhere(
          (m) => m['greenhouse_id'] == active,
          orElse: () => memberships.first,
        );
        greenhouseId = chosen['greenhouse_id'] as String;
        memberRole = (chosen['role'] as String?) ?? 'staff';
        final gh = await supa
            .from('greenhouses')
            .select()
            .eq('id', greenhouseId!)
            .single();
        greenhouseName = (gh['name'] as String?) ?? 'Greenhouse Saya';
        final lat = (gh['latitude'] as num?)?.toDouble();
        final lng = (gh['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null && !isLegacyFallbackCoord(lat, lng)) {
          greenhouseLat = lat;
          greenhouseLng = lng;
          locationSource = 'tersimpan';
          locationMessage = 'Koordinat greenhouse tersimpan di Supabase.';
          placeName = await fetchPlaceName(lat, lng);
        } else {
          // Baris lama tanpa koordinat / koordinat fallback lama:
          // anggap belum diatur, jangan tampilkan kota karangan.
          greenhouseLat = null;
          greenhouseLng = null;
          placeName = null;
          locationSource = 'belum';
          locationMessage =
              'Lokasi greenhouse belum diatur di Supabase. '
              'Ambil dari GPS atau isi manual di Profil.';
        }
      }
      if (syncDirty || pendingDeletes.isNotEmpty) {
        await syncNow();
      } else {
        await pullRemote();
      }
    } catch (e) {
      syncError =
          'Gagal terhubung ke Supabase: $e. Menampilkan data terakhir '
          'yang tersimpan di perangkat ini.';
    }
    if (mounted) setState(() => loggedIn = true);
    if (greenhouseLat == null) refreshLocation();
  }

  Future<void> _bootstrapGreenhouse(String userId) async {
    final id = newUuid();
    final name = localGreenhouseName;
    // Tanpa .select(): policy baca greenhouse hanya untuk anggota, dan
    // keanggotaan owner baru dibuat sesudahnya.
    await supa.from('greenhouses').insert({
      'id': id,
      'name': name,
      'latitude': greenhouseLat,
      'longitude': greenhouseLng,
      'created_by': userId,
    });
    await supa.from('greenhouse_members').insert({
      'greenhouse_id': id,
      'user_id': userId,
      'role': 'owner',
    });
    greenhouseId = id;
    greenhouseName = name;
    memberRole = 'owner';
    plants = [];
    tasks = [];
    growth = {};
  }

  Future<void> exitCloud() async {
    cloudUserId = null;
    greenhouseId = null;
    greenhouseName = '';
    memberRole = '';
    syncError = null;
    placeName = null;
    // Kembali ke data lokal apa adanya (tidak dihapus/ditimpa cloud).
    await loadState(localOnly: true);
    if (mounted) {
      setState(() {
        loggedIn = false;
        tab = 0;
      });
    }
  }

  String get _cacheKey => 'agrops_supabase_cache_$cloudUserId';

  Future<void> _loadCloudCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) {
        plants = [];
        tasks = [];
        growth = {};
        return;
      }
      final j = jsonDecode(raw) as Map<String, dynamic>;
      greenhouseId = j['greenhouseId'] as String?;
      greenhouseName = (j['greenhouseName'] as String?) ?? '';
      greenhouseLat = (j['greenhouseLat'] as num?)?.toDouble();
      greenhouseLng = (j['greenhouseLng'] as num?)?.toDouble();
      if (isLegacyFallbackCoord(greenhouseLat, greenhouseLng)) {
        greenhouseLat = null;
        greenhouseLng = null;
      }
      placeName = j['placeName'] as String?;
      memberRole = (j['memberRole'] as String?) ?? '';
      syncDirty = (j['syncDirty'] as bool?) ?? false;
      pendingDeletes = [
        for (final e in (j['pendingDeletes'] as List? ?? const []))
          Map<String, dynamic>.from(e as Map),
      ];
      plants = [
        for (final e in (j['plants'] as List? ?? const []))
          Plant.fromJson(e as Map<String, dynamic>),
      ];
      tasks = [
        for (final e in (j['tasks'] as List? ?? const []))
          CareTask.fromJson(e as Map<String, dynamic>),
      ];
      growth = {
        for (final e
            in ((j['growth'] as Map<String, dynamic>?) ?? const {}).entries)
          e.key: [
            for (final g in (e.value as List))
              GrowthLog.fromJson(g as Map<String, dynamic>),
          ],
      };
      lastSyncAt = DateTime.tryParse((j['lastSyncAt'] as String?) ?? '');
    } catch (_) {
      plants = [];
      tasks = [];
      growth = {};
    }
  }

  Future<void> saveCloudCache() async {
    if (cloudUserId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'greenhouseId': greenhouseId,
          'greenhouseName': greenhouseName,
          'greenhouseLat': greenhouseLat,
          'greenhouseLng': greenhouseLng,
          'placeName': placeName,
          'memberRole': memberRole,
          'syncDirty': syncDirty,
          'pendingDeletes': pendingDeletes,
          'lastSyncAt': lastSyncAt?.toIso8601String(),
          'plants': [for (final p in plants) p.toJson()],
          'tasks': [for (final t in tasks) t.toJson()],
          'growth': {
            for (final e in growth.entries)
              e.key: [for (final g in e.value) g.toJson()],
          },
        }),
      );
    } catch (_) {}
  }

  Future<Map<String, String>> _signedUrls(List<String> paths) async {
    final unique = paths.where((p) => p.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return {};
    final res = await supa.storage
        .from(photoBucket)
        .createSignedUrlsResult(unique, 60 * 60 * 24 * 7);
    return {
      for (final r in res)
        if (r is SignedUrlSuccess && r.signedUrl.isNotEmpty)
          r.path: r.signedUrl,
    };
  }

  /// Tarik seluruh data greenhouse aktif ke model state yang ada.
  Future<void> pullRemote() async {
    final gh = greenhouseId;
    if (gh == null) return;
    final plantRows = await supa
        .from('plants')
        .select()
        .eq('greenhouse_id', gh)
        .order('created_at', ascending: false);
    final plantIds = [for (final r in plantRows) r['id'] as String];
    final taskRows = await supa
        .from('care_tasks')
        .select()
        .eq('greenhouse_id', gh)
        .order('scheduled_at');
    final photoRows = plantIds.isEmpty
        ? const <Map<String, dynamic>>[]
        : await supa
              .from('plant_photos')
              .select()
              .inFilter('plant_id', plantIds)
              .order('taken_at', ascending: false);
    final logRows = plantIds.isEmpty
        ? const <Map<String, dynamic>>[]
        : await supa
              .from('growth_logs')
              .select()
              .inFilter('plant_id', plantIds)
              .order('recorded_at', ascending: false);
    // Riwayat identifikasi AI ikut ditarik (belum ada layar daftarnya).
    await supa.from('ai_identifications').select('id').eq('greenhouse_id', gh);

    final urls = await _signedUrls([
      for (final r in plantRows) (r['photo_path'] as String?) ?? '',
      for (final r in photoRows) (r['storage_path'] as String?) ?? '',
      for (final r in logRows) (r['photo_path'] as String?) ?? '',
    ]);

    final photosByPlant = <String, List<String>>{};
    for (final r in photoRows) {
      photosByPlant
          .putIfAbsent(r['plant_id'] as String, () => [])
          .add(r['storage_path'] as String);
    }
    final newPlants = <Plant>[];
    for (final r in plantRows) {
      final photoPath = r['photo_path'] as String?;
      final galleryPaths = <String>[
        ?photoPath,
        for (final p in photosByPlant[r['id']] ?? const <String>[])
          if (p != photoPath) p,
      ];
      final planted = DateTime.tryParse((r['planted_at'] as String?) ?? '');
      newPlants.add(
        Plant(
          id: r['id'] as String,
          name: (r['name'] as String?) ?? '',
          latin: (r['latin_name'] as String?) ?? '',
          block: (r['block'] as String?) ?? 'A',
          plantedAt: planted == null ? '' : formatTanggalId(planted),
          status: PlantStatus.values.firstWhere(
            (e) => e.name == r['status'],
            orElse: () => PlantStatus.sehat,
          ),
          photo: photoPath == null
              ? imgSeedling
              : (urls[photoPath] ?? imgSeedling),
          qty: (r['quantity'] as num?)?.toInt() ?? 1,
          notes: (r['notes'] as String?) ?? '',
          lat: (r['latitude'] as num?)?.toDouble(),
          lng: (r['longitude'] as num?)?.toDouble(),
          gallery: [for (final p in galleryPaths) urls[p] ?? imgSeedling],
          photoPath: photoPath,
          galleryPaths: galleryPaths,
        ),
      );
    }
    final byId = {for (final p in newPlants) p.id: p};
    final now = DateTime.now();
    final newTasks = <CareTask>[];
    for (final r in taskRows) {
      final scheduled =
          DateTime.tryParse((r['scheduled_at'] as String?) ?? '')?.toLocal() ??
          now;
      final (whenKey, label) = taskWhenLabel(scheduled, now);
      final plant = byId[r['plant_id']];
      newTasks.add(
        CareTask(
          id: r['id'] as String,
          activity: (r['activity'] as String?) ?? 'Pengecekan',
          plantName: plant?.name ?? 'Tanaman',
          block: plant?.block ?? 'A',
          time: label,
          when: whenKey,
          done: (r['done'] as bool?) ?? false,
          notif: (r['notify'] as bool?) ?? true,
          plantId: r['plant_id'] as String?,
          scheduledAt: scheduled,
        ),
      );
    }
    final newGrowth = <String, List<GrowthLog>>{};
    for (final r in logRows) {
      final recorded =
          DateTime.tryParse((r['recorded_at'] as String?) ?? '')?.toLocal() ??
          now;
      final photoPath = r['photo_path'] as String?;
      newGrowth
          .putIfAbsent(r['plant_id'] as String, () => [])
          .add(
            GrowthLog(
              formatTanggalId(recorded),
              (r['height_cm'] as num?)?.toDouble() ?? 0,
              (r['note'] as String?) ?? '',
              photoPath == null ? imgSprout : (urls[photoPath] ?? imgSprout),
              id: r['id'] as String,
              photoPath: photoPath,
            ),
          );
    }
    if (!mounted) return;
    setState(() {
      plants = newPlants;
      tasks = newTasks;
      growth = newGrowth;
      lastSyncAt = DateTime.now();
      syncError = null;
    });
    await saveCloudCache();
  }

  Map<String, dynamic> _plantRow(Plant p) => {
    'id': p.id,
    'greenhouse_id': greenhouseId,
    'name': p.name,
    'latin_name': p.latin,
    'block': p.block,
    'planted_at': parseTanggalId(p.plantedAt) == null
        ? null
        : dateOnlyIso(parseTanggalId(p.plantedAt)!),
    'status': p.status.name,
    'quantity': p.qty,
    'notes': p.notes,
    'latitude': p.lat,
    'longitude': p.lng,
    'photo_path': p.photoPath,
    'created_by': cloudUserId,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  Map<String, dynamic> _taskRow(CareTask t) => {
    'id': t.id,
    'greenhouse_id': greenhouseId,
    'plant_id': t.plantId,
    'activity': t.activity,
    'scheduled_at':
        (t.scheduledAt ?? scheduledAtFor(t.when, t.time, DateTime.now()))
            .toUtc()
            .toIso8601String(),
    'done': t.done,
    'notify': t.notif,
    'created_by': cloudUserId,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  /// Unggah foto data-URI ke bucket privat; kembalikan (path, signedUrl).
  Future<(String, String)> _uploadPhoto(String dataUri, String folder) async {
    final bytes = photoBytes(dataUri);
    if (bytes == null) throw Exception('Foto tidak valid.');
    final path = '$greenhouseId/$folder/${newUuid()}.jpg';
    await supa.storage
        .from(photoBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
    final url = await supa.storage
        .from(photoBucket)
        .createSignedUrl(path, 60 * 60 * 24 * 7);
    return (path, url);
  }

  Future<void> _upsertPlantRemote(Plant p) async {
    if (isDataPhoto(p.photo)) {
      final (path, url) = await _uploadPhoto(p.photo, p.id);
      p.photoPath = path;
      p.photo = url;
      if (!p.galleryPaths.contains(path)) {
        p.gallery = [url, ...p.gallery.where((g) => !isDataPhoto(g))];
        p.galleryPaths = [path, ...p.galleryPaths];
      }
    }
    await supa.from('plants').upsert(_plantRow(p));
    if (p.photoPath != null) {
      final existing = await supa
          .from('plant_photos')
          .select('id')
          .eq('storage_path', p.photoPath!)
          .maybeSingle();
      if (existing == null) {
        await supa.from('plant_photos').insert({
          'id': newUuid(),
          'plant_id': p.id,
          'storage_path': p.photoPath,
          'created_by': cloudUserId,
        });
      }
    }
  }

  Future<void> _upsertTaskRemote(CareTask t) async {
    t.plantId ??= plants.where((p) => p.name == t.plantName).firstOrNull?.id;
    await supa.from('care_tasks').upsert(_taskRow(t));
  }

  /// Jalankan operasi push; kegagalan ditampilkan, bukan disembunyikan.
  void pushRemote(Future<void> Function() op, String label) {
    if (!cloudMode) return;
    () async {
      if (mounted) setState(() => syncing = true);
      try {
        await op();
        syncError = null;
        lastSyncAt = DateTime.now();
      } catch (e) {
        syncDirty = true;
        syncError =
            'Gagal sinkron $label ke Supabase. Perubahan tersimpan di '
            'perangkat ini — ketuk Coba Lagi saat online.';
      }
      if (mounted) setState(() => syncing = false);
      await saveCloudCache();
    }();
  }

  void _queueDelete(String table, String id) {
    pendingDeletes.add({'table': table, 'id': id});
  }

  Future<void> _flushPendingDeletes() async {
    final remaining = <Map<String, dynamic>>[];
    for (final d in pendingDeletes) {
      try {
        if (d['table'] == 'storage') {
          await supa.storage.from(photoBucket).remove([d['id'] as String]);
        } else {
          await supa.from(d['table'] as String).delete().eq('id', d['id']);
        }
      } catch (_) {
        remaining.add(d);
      }
    }
    pendingDeletes = remaining;
  }

  /// Sinkron manual/ulang: kirim perubahan lokal, lalu tarik terbaru.
  /// Konflik: yang terakhir menulis menang (last-write-wins per baris).
  Future<void> syncNow() async {
    if (!cloudMode) return;
    if (mounted) setState(() => syncing = true);
    try {
      await _flushPendingDeletes();
      for (final p in plants) {
        if (isUuid(p.id)) await _upsertPlantRemote(p);
      }
      for (final t in tasks) {
        if (isUuid(t.id)) await _upsertTaskRemote(t);
      }
      for (final e in growth.entries) {
        for (final log in e.value) {
          if (log.id.isNotEmpty && isUuid(log.id)) {
            await _upsertGrowthRemote(e.key, log);
          }
        }
      }
      await pullRemote();
      syncDirty = pendingDeletes.isNotEmpty;
      syncError = syncDirty
          ? 'Sebagian penghapusan belum terkirim. Coba lagi saat online.'
          : null;
    } catch (e) {
      syncDirty = true;
      syncError =
          'Sinkronisasi gagal: $e. Data lokal di perangkat ini tetap aman.';
    }
    if (mounted) setState(() => syncing = false);
    await saveCloudCache();
  }

  Future<GrowthLog> _upsertGrowthRemote(String plantId, GrowthLog log) async {
    var result = log;
    if (isDataPhoto(log.photo)) {
      final (path, url) = await _uploadPhoto(log.photo, plantId);
      result = GrowthLog(
        log.date,
        log.heightCm,
        log.note,
        url,
        id: log.id.isEmpty ? newUuid() : log.id,
        photoPath: path,
      );
    } else if (log.id.isEmpty) {
      result = GrowthLog(
        log.date,
        log.heightCm,
        log.note,
        log.photo,
        id: newUuid(),
        photoPath: log.photoPath,
      );
    }
    final recorded = parseTanggalId(result.date) ?? DateTime.now();
    await supa.from('growth_logs').upsert({
      'id': result.id,
      'plant_id': plantId,
      'recorded_at': recorded.toUtc().toIso8601String(),
      'height_cm': result.heightCm,
      'note': result.note,
      'photo_path': result.photoPath,
      'created_by': cloudUserId,
    });
    return result;
  }

  Future<String?> joinGreenhouse(String id) async {
    if (!isUuid(id)) return 'ID greenhouse tidak valid (harus UUID).';
    if (id == greenhouseId) return 'Kamu sudah berada di greenhouse ini.';
    try {
      await supa.from('greenhouse_members').insert({
        'greenhouse_id': id,
        'user_id': cloudUserId,
        'role': 'staff',
      });
    } catch (e) {
      if (e.toString().contains('duplicate') ||
          e.toString().contains('23505')) {
        // Sudah anggota: lanjut pindah greenhouse aktif di bawah.
      } else if (isRlsDenied(e)) {
        return 'Server menolak gabung langsung (aturan keamanan RLS). '
            'Minta owner greenhouse menambahkan ID Pengguna kamu dari '
            'Profil mereka, lalu sinkronkan lagi.';
      } else {
        return 'Gagal gabung greenhouse: $e';
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agrops_active_greenhouse', id);
    final user = supa.auth.currentUser;
    if (user != null) {
      cloudUserId = null; // paksa enterCloud membaca ulang keanggotaan
      await enterCloud(user);
    }
    return 'Berhasil gabung ke $greenhouseName.';
  }

  Future<String?> addMember(String userId) async {
    if (!isUuid(userId)) return 'ID Pengguna tidak valid (harus UUID).';
    try {
      await supa.from('greenhouse_members').insert({
        'greenhouse_id': greenhouseId,
        'user_id': userId,
        'role': 'staff',
      });
      return 'Anggota ditambahkan sebagai staff. Minta mereka membuka '
          'aplikasi dan menyinkronkan.';
    } catch (e) {
      if (e.toString().contains('duplicate') ||
          e.toString().contains('23505')) {
        return 'Pengguna itu sudah menjadi anggota greenhouse ini.';
      }
      if (e.toString().contains('foreign key') ||
          e.toString().contains('23503')) {
        return 'ID Pengguna tidak ditemukan. Pastikan staf sudah mendaftar '
            'dan mengonfirmasi email, lalu salin ID dari Profil mereka.';
      }
      return 'Gagal menambah anggota: $e';
    }
  }

  void recordAiIdentification(
    String photo,
    List<AiCandidate> candidates,
    bool isDemo,
    String providerLabel,
    String careNotes,
  ) {
    if (!cloudMode || candidates.isEmpty) return;
    pushRemote(() async {
      String? path;
      if (isDataPhoto(photo)) {
        final (p, _) = await _uploadPhoto(photo, 'ai-identifications');
        path = p;
      }
      await supa.from('ai_identifications').insert({
        'id': newUuid(),
        'greenhouse_id': greenhouseId,
        'user_id': cloudUserId,
        'photo_path': path,
        'candidates': [
          for (final c in candidates)
            {
              'name': c.name,
              'latin': c.latin,
              'score': c.score,
              'demo': isDemo,
              'provider': providerLabel,
              if (careNotes.isNotEmpty) 'care_notes': careNotes,
            },
        ],
        'selected_species': candidates.first.latin.isEmpty
            ? candidates.first.name
            : candidates.first.latin,
        'selected_score': candidates.first.score,
      });
    }, 'hasil identifikasi AI');
  }

  Future<void> loadState({bool localOnly = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storeKey);
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        plants = [
          for (final e in (j['plants'] as List? ?? const []))
            Plant.fromJson(e as Map<String, dynamic>),
        ];
        tasks = [
          for (final e in (j['tasks'] as List? ?? const []))
            CareTask.fromJson(e as Map<String, dynamic>),
        ];
        growth = {
          for (final e
              in ((j['growth'] as Map<String, dynamic>?) ?? const {}).entries)
            e.key: [
              for (final g in (e.value as List))
                GrowthLog.fromJson(g as Map<String, dynamic>),
            ],
        };
        notifEnabled = (j['notif'] as bool?) ?? true;
        aiSettings = AiProviderSettings.fromJson(
          j['aiProvider'] as Map<String, dynamic>?,
        );
        apiKey = (j['apiKey'] as String?) ?? '';
        accountName = (j['accountName'] as String?) ?? accountName;
        accountEmail = (j['accountEmail'] as String?) ?? accountEmail;
        accountPassHash = j['accountPassHash'] as String?;
        loggedIn = (j['loggedIn'] as bool?) ?? false;
        localGreenhouseName =
            (j['localGreenhouseName'] as String?) ?? localGreenhouseName;
        greenhouseLat = (j['greenhouseLat'] as num?)?.toDouble();
        greenhouseLng = (j['greenhouseLng'] as num?)?.toDouble();
        placeName = j['placeName'] as String?;
        locationSource = (j['locationSource'] as String?) ?? 'belum';
        locationMessage = (j['locationMessage'] as String?) ?? locationMessage;
        // Migrasi data lama: koordinat fallback karangan versi sebelum
        // perbaikan dianggap belum diatur (termasuk di tanaman contoh).
        final legacyFallback = (j['locationIsFallback'] as bool?) ?? false;
        if (legacyFallback &&
            isLegacyFallbackCoord(greenhouseLat, greenhouseLng)) {
          greenhouseLat = null;
          greenhouseLng = null;
          placeName = null;
          locationSource = 'belum';
          locationMessage =
              'Lokasi belum diatur. Ambil dari GPS atau isi manual di Profil.';
        }
        for (final plant in plants) {
          if (isLegacyFallbackCoord(plant.lat, plant.lng)) {
            plant.lat = null;
            plant.lng = null;
          }
        }
      } else {
        // Pertama kali: seed data contoh lalu simpan.
        await saveState();
      }
    } catch (_) {
      // Penyimpanan korup/tidak tersedia: lanjut dengan seed.
    }
    if (!localOnly && supabaseConfigured) {
      try {
        await _initCloudSession().timeout(const Duration(seconds: 25));
      } catch (_) {
        // Sesi cloud tidak terpulihkan tepat waktu: tampilkan login,
        // listener auth tetap aktif untuk percobaan berikutnya.
      }
    }
    if (mounted) setState(() => loaded = true);
  }

  Future<void> saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cloudMode) {
        // Mode cloud tidak menimpa data lokal: hanya pengaturan bersama
        // (notifikasi, API key, lokasi) yang diperbarui di blob lokal.
        final raw = prefs.getString(_storeKey);
        final j = raw == null
            ? <String, dynamic>{}
            : jsonDecode(raw) as Map<String, dynamic>;
        j.addAll({
          'notif': notifEnabled,
          'apiKey': apiKey,
          'aiProvider': aiSettings.toJson(),
          'accountName': accountName,
          'accountEmail': accountEmail,
          'localGreenhouseName': localGreenhouseName,
          'greenhouseLat': greenhouseLat,
          'greenhouseLng': greenhouseLng,
          'placeName': placeName,
          'locationSource': locationSource,
          'locationMessage': locationMessage,
        });
        await prefs.setString(_storeKey, jsonEncode(j));
        return;
      }
      await prefs.setString(
        _storeKey,
        jsonEncode({
          'plants': [for (final p in plants) p.toJson()],
          'tasks': [for (final t in tasks) t.toJson()],
          'growth': {
            for (final e in growth.entries)
              e.key: [for (final g in e.value) g.toJson()],
          },
          'notif': notifEnabled,
          'apiKey': apiKey,
          'aiProvider': aiSettings.toJson(),
          'accountName': accountName,
          'accountEmail': accountEmail,
          'accountPassHash': accountPassHash,
          'loggedIn': loggedIn,
          'localGreenhouseName': localGreenhouseName,
          'greenhouseLat': greenhouseLat,
          'greenhouseLng': greenhouseLng,
          'placeName': placeName,
          'locationSource': locationSource,
          'locationMessage': locationMessage,
        }),
      );
    } catch (_) {}
  }

  void persist() {
    saveState();
    if (cloudMode) saveCloudCache();
  }

  Future<String?> handleAuth({
    required String name,
    required String email,
    required String password,
    required bool register,
  }) async {
    if (supabaseConfigured) {
      try {
        if (register) {
          final res = await supa.auth.signUp(
            email: email,
            password: password,
            data: {'display_name': name},
            emailRedirectTo: authRedirectUrl,
          );
          if (res.session != null && res.user != null) {
            await enterCloud(res.user!, displayName: name);
            return null;
          }
          return 'INFO:Akun dibuat. Link konfirmasi dikirim ke $email — '
              'klik link itu (periksa juga folder spam), lalu masuk di sini.';
        }
        final res = await supa.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (res.user != null) await enterCloud(res.user!);
        return null;
      } catch (e) {
        return authErrorId(e);
      }
    }
    if (register) {
      accountName = name.isEmpty ? accountName : name;
      accountEmail = email;
      accountPassHash = hashPassword(password);
    } else if (accountPassHash != null) {
      if (email != accountEmail || hashPassword(password) != accountPassHash) {
        return 'Email atau password tidak cocok dengan akun lokal di perangkat ini.';
      }
    } else {
      // Login pertama (akun demo): buat akun lokal dari kredensial ini.
      accountEmail = email;
      accountPassHash = hashPassword(password);
      if (name.isNotEmpty) accountName = name;
    }
    setState(() => loggedIn = true);
    await saveState();
    if (greenhouseLat == null) refreshLocation();
    return null;
  }

  Future<String?> handleForgotPassword(String email) async {
    if (!supabaseConfigured) {
      return 'Mode lokal: password hanya tersimpan di perangkat ini, '
          'tidak ada reset lewat email.';
    }
    try {
      await supa.auth.resetPasswordForEmail(email, redirectTo: authRedirectUrl);
      return 'INFO:Link reset password dikirim ke $email bila akun itu '
          'terdaftar. Periksa kotak masuk dan folder spam.';
    } catch (e) {
      return authErrorId(e);
    }
  }

  /// Dorong nama/koordinat greenhouse ke Supabase (kolom yang sudah
  /// ada: greenhouses.name/latitude/longitude). Policy hanya owner
  /// yang boleh update; kegagalan dikembalikan sebagai pesan jujur.
  Future<String?> _pushGreenhouseToCloud() async {
    if (!cloudMode) return null;
    try {
      await supa
          .from('greenhouses')
          .update({
            'name': activeGreenhouseName,
            'latitude': greenhouseLat,
            'longitude': greenhouseLng,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', greenhouseId!);
      return null;
    } catch (e) {
      return 'Tersimpan di perangkat ini, tetapi gagal memperbarui '
          'Supabase${memberRole == 'owner' ? '' : ' (hanya owner yang dapat mengubah data greenhouse)'}.';
    }
  }

  Future<void> refreshLocation() async {
    final r = await fetchDeviceLocation();
    if (!mounted) return;
    if (r.hasLocation) {
      final name = await fetchPlaceName(r.lat!, r.lng!);
      if (!mounted) return;
      setState(() {
        greenhouseLat = r.lat;
        greenhouseLng = r.lng;
        placeName = name;
        locationSource = 'gps';
        locationMessage = r.message;
      });
      persist();
      await _pushGreenhouseToCloud();
    } else {
      setState(() {
        locationMessage = greenhouseLat == null
            ? '${r.message} Lokasi tetap belum diatur.'
            : '${r.message} Memakai koordinat greenhouse tersimpan.';
      });
      persist();
    }
  }

  Future<void> setManualLocation(double lat, double lng) async {
    final name = await fetchPlaceName(lat, lng);
    if (!mounted) return;
    setState(() {
      greenhouseLat = lat;
      greenhouseLng = lng;
      placeName = name;
      locationSource = 'manual';
      locationMessage = 'Koordinat diisi manual.';
    });
    persist();
    final err = await _pushGreenhouseToCloud();
    if (err != null) showSnack(err);
  }

  Future<String?> saveGreenhouseName(String name) async {
    setState(() {
      if (cloudMode) {
        greenhouseName = name;
      } else {
        localGreenhouseName = name;
      }
    });
    persist();
    return _pushGreenhouseToCloud();
  }

  Future<String?> saveUserName(String name) async {
    setState(() => accountName = name);
    persist();
    if (cloudMode) {
      try {
        await supa.from('profiles').upsert({
          'id': cloudUserId,
          'display_name': name,
        });
      } catch (_) {
        return 'Nama tersimpan di perangkat ini, gagal sinkron ke Supabase.';
      }
    }
    return null;
  }

  void toggleTask(CareTask t) {
    setState(() => t.done = !t.done);
    persist();
    pushRemote(() => _upsertTaskRemote(t), 'jadwal ${t.activity}');
  }

  void showSnack(String msg) => messengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AgroColors.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );

  /// Buat jadwal otomatis untuk [plant]; kembalikan jumlah tugas baru.
  /// Anti-duplikat di generator; tersimpan lokal + push Supabase.
  int createAutoSchedule(Plant plant, {bool push = true}) {
    // Samakan scheduledAt tugas lama agar anti-duplikat bekerja.
    for (final t in tasks) {
      t.scheduledAt ??= scheduledAtFor(t.when, t.time, DateTime.now());
      t.plantId ??= plants.where((p) => p.name == t.plantName).firstOrNull?.id;
    }
    final created = generateAutoTasks(
      plantId: plant.id,
      plantName: plant.name,
      latin: plant.latin,
      block: plant.block,
      status: plant.status,
      plantedAt: parseTanggalId(plant.plantedAt),
      from: DateTime.now(),
      existing: tasks,
      idFactory: newUuid,
    );
    if (created.isEmpty) return 0;
    setState(() {
      tasks.addAll(created);
      tasks.sort(
        (a, b) => (a.scheduledAt ?? DateTime(2100)).compareTo(
          b.scheduledAt ?? DateTime(2100),
        ),
      );
    });
    persist();
    if (push) {
      pushRemote(() async {
        for (final t in created) {
          await _upsertTaskRemote(t);
        }
      }, 'jadwal otomatis ${plant.name}');
    }
    return created.length;
  }

  Future<Plant?> editPlant(Plant plant) async {
    final edited = await navKey.currentState!.push<Plant>(
      MaterialPageRoute(builder: (_) => PlantFormScreen(initial: plant)),
    );
    if (edited != null) {
      setState(() {
        final i = plants.indexWhere((p) => p.id == plant.id);
        if (i >= 0) plants[i] = edited;
        // Nama/blok tugas mengikuti tanaman hasil edit.
        for (final t in tasks.where((t) => t.plantId == plant.id)) {
          t.plantName = edited.name;
          t.block = edited.block;
        }
      });
      persist();
      pushRemote(() async {
        await _upsertPlantRemote(edited);
        if (mounted) setState(() {});
        persist();
      }, 'tanaman ${edited.name}');
      showSnack('${edited.name} berhasil diperbarui.');
    }
    return edited;
  }

  void editGrowthLog(Plant plant, GrowthLog oldLog, GrowthLog newLog) {
    setState(() {
      final list = growth.putIfAbsent(plant.id, () => []);
      final i = list.indexOf(oldLog);
      if (i >= 0) {
        list[i] = newLog;
      } else {
        list.insert(0, newLog);
      }
    });
    persist();
    pushRemote(() async {
      final saved = await _upsertGrowthRemote(plant.id, newLog);
      setState(() {
        final list = growth[plant.id] ?? [];
        final i = list.indexOf(newLog);
        if (i >= 0) list[i] = saved;
      });
      persist();
    }, 'edit log pertumbuhan ${plant.name}');
    showSnack('Log pertumbuhan ${plant.name} diperbarui.');
  }

  Future<void> openPlant(Plant plant) async {
    await navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => PlantDetailScreen(
          plant: plant,
          tasks: tasks,
          onToggleTask: toggleTask,
          onEdit: () => editPlant(plant),
          growthLogs: growth[plant.id] ?? const [],
          onAutoSchedule: createAutoSchedule,
          onEditGrowthLog: (oldLog, newLog) =>
              editGrowthLog(plant, oldLog, newLog),
          onGalleryChanged: persist,
          onGalleryPhotoReplaced: (index, data) {
            if (!cloudMode) {
              setState(() => plant.gallery[index] = data);
              persist();
              return;
            }
            final oldPath = index < plant.galleryPaths.length
                ? plant.galleryPaths[index]
                : '';
            pushRemote(() async {
              final (path, url) = await _uploadPhoto(data, plant.id);
              await supa.from('plant_photos').insert({
                'id': newUuid(),
                'plant_id': plant.id,
                'storage_path': path,
                'created_by': cloudUserId,
              });
              if (oldPath.isNotEmpty) {
                await supa
                    .from('plant_photos')
                    .delete()
                    .eq('storage_path', oldPath);
                _queueDelete('storage', oldPath);
                await _flushPendingDeletes();
              }
              setState(() {
                plant.gallery[index] = url;
                if (index < plant.galleryPaths.length) {
                  plant.galleryPaths[index] = path;
                }
                if (index == 0) {
                  plant.photo = url;
                  plant.photoPath = path;
                }
              });
              persist();
            }, 'ganti foto dokumentasi ${plant.name}');
          },
          onGalleryPhotoAdded: cloudMode
              ? (data) => pushRemote(() async {
                  final (path, url) = await _uploadPhoto(data, plant.id);
                  await supa.from('plant_photos').insert({
                    'id': newUuid(),
                    'plant_id': plant.id,
                    'storage_path': path,
                    'created_by': cloudUserId,
                  });
                  setState(() {
                    plant.gallery.insert(0, url);
                    plant.galleryPaths.insert(0, path);
                  });
                  persist();
                }, 'foto dokumentasi ${plant.name}')
              : null,
          onGalleryPhotoRemoved: cloudMode
              ? (entry, path) {
                  _queueDelete('storage', path);
                  pushRemote(() async {
                    await supa
                        .from('plant_photos')
                        .delete()
                        .eq('storage_path', path);
                    await _flushPendingDeletes();
                    persist();
                  }, 'hapus foto dokumentasi');
                }
              : null,
          onDelete: () {
            setState(() {
              plants.removeWhere((p) => p.id == plant.id);
              growth.remove(plant.id);
              tasks.removeWhere((t) => t.plantId == plant.id);
            });
            persist();
            if (cloudMode) {
              _queueDelete('plants', plant.id);
              for (final path in plant.galleryPaths) {
                if (path.isNotEmpty) _queueDelete('storage', path);
              }
              pushRemote(_flushPendingDeletes, 'hapus tanaman ${plant.name}');
            }
            navKey.currentState!.pop();
            showSnack('${plant.name} dihapus dari data tanaman.');
          },
          onOpenGrowth: () => navKey.currentState!.push(
            MaterialPageRoute(
              builder: (_) => GrowthScreen(
                plantName: plant.name,
                block: plant.block,
                logs: growth[plant.id] ?? const [],
                onEditLog: (oldLog, newLog) =>
                    editGrowthLog(plant, oldLog, newLog),
                onAddLog: (log) {
                  setState(
                    () => growth.putIfAbsent(plant.id, () => []).insert(0, log),
                  );
                  persist();
                  pushRemote(() async {
                    final saved = await _upsertGrowthRemote(plant.id, log);
                    setState(() {
                      final list = growth[plant.id] ?? [];
                      final i = list.indexOf(log);
                      if (i >= 0) list[i] = saved;
                    });
                    persist();
                  }, 'log pertumbuhan ${plant.name}');
                },
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> addPlant() async {
    final result = await navKey.currentState!.push<Plant>(
      MaterialPageRoute(builder: (_) => const PlantFormScreen()),
    );
    if (result != null) {
      final plant = cloudMode && !isUuid(result.id)
          ? Plant(
              id: newUuid(),
              name: result.name,
              latin: result.latin,
              block: result.block,
              plantedAt: result.plantedAt,
              status: result.status,
              photo: result.photo,
              qty: result.qty,
              notes: result.notes,
              lat: result.lat,
              lng: result.lng,
              gallery: result.gallery,
              autoSchedule: result.autoSchedule,
            )
          : result;
      setState(() {
        plants.insert(0, plant);
        plantFilter = 'Semua';
        tab = 1;
      });
      final autoCount = result.autoSchedule
          ? createAutoSchedule(plant, push: false)
          : 0;
      persist();
      pushRemote(() async {
        await _upsertPlantRemote(plant);
        for (final t in tasks.where((t) => t.plantId == plant.id && t.auto)) {
          await _upsertTaskRemote(t);
        }
        if (mounted) setState(() {});
        persist();
      }, 'tanaman ${plant.name}');
      showSnack(
        autoCount > 0
            ? '${plant.name} ditambahkan ke Blok ${plant.block} · '
                  '$autoCount jadwal otomatis dibuat.'
            : '${plant.name} ditambahkan ke Blok ${plant.block}.',
      );
    }
  }

  void openAi() {
    navKey.currentState!.push(
      MaterialPageRoute(
        builder: (_) => AiCaptureScreen(
          apiKey: apiKey,
          aiSettings: aiSettings,
          accessTokenProvider: currentSupabaseAccessToken,
          onIdentified: recordAiIdentification,
          onSavePlant: (result) {
            final plant = cloudMode && !isUuid(result.id)
                ? Plant(
                    id: newUuid(),
                    name: result.name,
                    latin: result.latin,
                    block: result.block,
                    plantedAt: result.plantedAt,
                    status: result.status,
                    photo: result.photo,
                    qty: result.qty,
                    notes: result.notes,
                    lat: result.lat,
                    lng: result.lng,
                    gallery: result.gallery,
                    autoSchedule: result.autoSchedule,
                  )
                : result;
            setState(() {
              plants.insert(0, plant);
              plantFilter = 'Semua';
              tab = 1;
            });
            // Sejak scan: jadwal otomatis selalu dibuat begitu
            // tanaman hasil identifikasi disimpan.
            final autoCount = createAutoSchedule(plant, push: false);
            persist();
            pushRemote(() async {
              await _upsertPlantRemote(plant);
              for (final t in tasks.where(
                (t) => t.plantId == plant.id && t.auto,
              )) {
                await _upsertTaskRemote(t);
              }
              if (mounted) setState(() {});
              persist();
            }, 'tanaman ${plant.name} dari AI');
            showSnack(
              autoCount > 0
                  ? '${plant.name} tersimpan dari hasil scan · '
                        '$autoCount jadwal otomatis dibuat. '
                        'Edit/tambah di tab Jadwal.'
                  : '${plant.name} tersimpan dari hasil scan.',
            );
          },
        ),
      ),
    );
  }

  Widget dashboard() => DashboardScreen(
    plants: plants,
    tasks: tasks,
    lat: greenhouseLat,
    lng: greenhouseLng,
    greenhouseName: activeGreenhouseName,
    placeName: placeName,
    locationMessage: locationMessage,
    onRefreshLocation: refreshLocation,
    onSetManualLocation: setManualLocation,
    onOpenPlants: () => setState(() {
      plantFilter = 'Semua';
      tab = 1;
    }),
    onOpenProfile: () => setState(() => tab = 3),
    userName: accountName,
    onToggleTask: toggleTask,
    onOpenAi: openAi,
    onSeeSchedule: () => setState(() => tab = 2),
    onSeeAttention: () => setState(() {
      plantFilter = 'Perlu Perhatian';
      tab = 1;
    }),
    onOpenPlant: openPlant,
  );

  Widget plantList() => PlantListScreen(
    key: ValueKey('plants-$plantFilter'),
    plants: plants,
    tasks: tasks,
    initialFilter: plantFilter,
    onOpenPlant: openPlant,
    onAddPlant: addPlant,
    onEditPlant: editPlant,
  );

  Widget schedule() => ScheduleScreen(
    tasks: tasks,
    plants: plants,
    onToggleTask: toggleTask,
    onAutoSchedule: createAutoSchedule,
    onSaveTask: (incoming) {
      var t = incoming;
      if (cloudMode && !isUuid(t.id)) {
        t = CareTask(
          id: newUuid(),
          activity: t.activity,
          plantName: t.plantName,
          block: t.block,
          time: t.time,
          when: t.when,
          done: t.done,
          notif: t.notif,
          plantId: t.plantId,
          scheduledAt: t.scheduledAt,
          auto: t.auto,
        );
      }
      // Hormati tanggal pilihan user (edit tugas mendatang tidak
      // menggesernya jadi besok).
      t.scheduledAt ??= scheduledAtFor(t.when, t.time, DateTime.now());
      final (whenKey, label) = taskWhenLabel(t.scheduledAt!, DateTime.now());
      t.when = t.done && whenKey == 'today' ? 'today' : whenKey;
      t.time = label;
      t.plantId ??= plants.where((p) => p.name == t.plantName).firstOrNull?.id;
      final matched = plants.where((p) => p.name == t.plantName).firstOrNull;
      if (matched != null) t.plantId = matched.id;
      setState(() {
        if (!tasks.any((e) => e.id == t.id)) tasks.insert(0, t);
      });
      persist();
      pushRemote(() => _upsertTaskRemote(t), 'jadwal ${t.activity}');
      showSnack('Jadwal ${t.activity} ${t.plantName} tersimpan.');
    },
    onDeleteTask: (t) {
      setState(() => tasks.removeWhere((e) => e.id == t.id));
      persist();
      if (cloudMode && isUuid(t.id)) {
        _queueDelete('care_tasks', t.id);
        pushRemote(_flushPendingDeletes, 'hapus jadwal');
      }
      showSnack('Jadwal dihapus.');
    },
  );

  Widget profile() => ProfileScreen(
    userName: accountName,
    userEmail: accountEmail,
    notifEnabled: notifEnabled,
    onNotifChanged: (v) {
      setState(() => notifEnabled = v);
      persist();
    },
    apiKey: apiKey,
    onApiKeyChanged: (v) {
      setState(() => apiKey = v);
      persist();
    },
    aiSettings: aiSettings,
    onAiSettingsChanged: (v) {
      setState(() => aiSettings = v);
      persist();
    },
    lat: greenhouseLat,
    lng: greenhouseLng,
    placeName: placeName,
    locationMessage: locationMessage,
    onRefreshLocation: refreshLocation,
    onSetManualLocation: setManualLocation,
    onSaveGreenhouseName: saveGreenhouseName,
    onSaveUserName: saveUserName,
    cloudMode: cloudMode,
    greenhouseName: activeGreenhouseName,
    greenhouseId: greenhouseId ?? '',
    userId: cloudUserId ?? '',
    memberRole: memberRole,
    syncStatusText: syncStatusText,
    onJoinGreenhouse: joinGreenhouse,
    onAddMember: addMember,
    onSyncNow: syncNow,
    accessTokenProvider: currentSupabaseAccessToken,
    onLogout: () async {
      if (supabaseConfigured && cloudUserId != null) {
        try {
          await supa.auth.signOut();
        } catch (_) {}
        await exitCloud();
      } else {
        setState(() {
          loggedIn = false;
          tab = 0;
        });
        persist();
      }
    },
  );

  Widget shell() {
    final pages = [dashboard(), plantList(), schedule(), profile()];
    return Scaffold(
      body: Column(
        children: [
          if (supabaseConfigured && cloudUserId != null)
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: syncError != null
                      ? AgroColors.warningContainer
                      : AgroColors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      syncing
                          ? Icons.sync
                          : syncError != null
                          ? Icons.cloud_off_outlined
                          : Icons.cloud_done_outlined,
                      size: 17,
                      color: syncError != null
                          ? AgroColors.warning
                          : AgroColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        syncStatusText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AgroColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (syncError != null)
                      TextButton(
                        onPressed: syncing ? null : syncNow,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(child: pages[tab]),
        ],
      ),
      bottomNavigationBar: AgroBottomNav(
        tab,
        onScan: openAi,
        onTap: (i) => setState(() {
          tab = i;
          if (i == 1 && plantFilter != 'Semua') {
            // Filter dari KPI dashboard hanya sekali pakai.
            Future.microtask(() => plantFilter = 'Semua');
          }
        }),
      ),
    );
  }

  /// Render satu halaman penuh — dipakai screenshot per halaman (?screen=…).
  Widget singleScreen(String name) {
    final p = plants.firstOrNull ?? samplePlants().first;
    return switch (name) {
      'auth' => AuthScreen(
        onLogin: handleAuth,
        cloudMode: supabaseConfigured,
        onForgotPassword: handleForgotPassword,
      ),
      'plants' => withNav(plantList(), 1, onScan: openAi),
      'detail' => PlantDetailScreen(
        plant: p,
        tasks: tasks,
        onToggleTask: toggleTask,
        onEdit: () => editPlant(p),
        onAutoSchedule: createAutoSchedule,
        growthLogs: growth[p.id] ?? const [],
        onGalleryChanged: persist,
      ),
      'detail-galeri' => PlantDetailScreen(
        plant: p,
        tasks: tasks,
        onToggleTask: toggleTask,
        growthLogs: growth[p.id] ?? const [],
        onGalleryChanged: persist,
        initialTab: 2,
      ),
      'form' => const PlantFormScreen(),
      'schedule' => withNav(schedule(), 2, onScan: openAi),
      'schedule-auto' => withNav(
        ScheduleScreen(
          tasks: [
            ...generateAutoTasks(
              plantId: p.id,
              plantName: p.name,
              latin: p.latin,
              block: p.block,
              status: p.status,
              plantedAt: parseTanggalId(p.plantedAt),
              from: DateTime.now(),
              idFactory: newUuid,
            ),
          ],
          plants: plants,
          onToggleTask: toggleTask,
          onAutoSchedule: createAutoSchedule,
          initialTab: 1,
        ),
        2,
        onScan: openAi,
      ),
      'growth' => const GrowthScreen(),
      'ai' => AiCaptureScreen(
        apiKey: apiKey,
        aiSettings: aiSettings,
        accessTokenProvider: currentSupabaseAccessToken,
        onSavePlant: (_) {},
      ),
      'ai-result' => const AiResultScreen(),
      'profile' => withNav(profile(), 3, onScan: openAi),
      'design' => const DesignSystemScreen(),
      _ => withNav(dashboard(), 0, onScan: openAi),
    };
  }

  /// Mockup board: 10 artboard 390×844 dari widget yang sama persis
  /// dengan aplikasi berjalan — bukan gambar tempelan.
  Widget board() {
    final p = plants.firstOrNull ?? samplePlants().first;
    final boards = <(String, Widget)>[
      ('M01 · Design System', const DesignSystemScreen()),
      ('M02 · Authentication', const AuthScreen()),
      ('M03 · Dashboard', withNav(dashboard(), 0, onScan: openAi)),
      (
        'M04 · Daftar Tanaman',
        withNav(
          PlantListScreen(plants: plants, tasks: tasks, onEditPlant: editPlant),
          1,
          onScan: openAi,
        ),
      ),
      (
        'M05 · Detail Tanaman',
        PlantDetailScreen(
          plant: p,
          tasks: tasks,
          onToggleTask: toggleTask,
          onEdit: () => editPlant(p),
          onAutoSchedule: createAutoSchedule,
          growthLogs: growth[p.id] ?? const [],
        ),
      ),
      ('M06 · Form Tanaman', const PlantFormScreen()),
      ('M07 · Jadwal Perawatan', withNav(schedule(), 2, onScan: openAi)),
      ('M08 · Riwayat Pertumbuhan', const GrowthScreen()),
      ('M09 · AI Identification', const AiResultScreen()),
      ('M10 · Profile & Settings', withNav(profile(), 3, onScan: openAi)),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFE4ECE6),
      body: Center(
        child: SizedBox(
          width: 5 * 264 + 4 * 18,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AgroColors.secondary, AgroColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AGROPS — Mockup 10 Artboard',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AgroColors.textPrimary,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'Smart Agriculture & Greenhouse Operations · Material 3 · 390×844 · Plus Jakarta Sans',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AgroColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AgroColors.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Flutter · render asli',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 18,
                runSpacing: 16,
                children: [
                  for (final (label, screen) in boards)
                    SizedBox(
                      width: 264,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AgroColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.16),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: SizedBox(
                                width: 264,
                                height: 264 * 844 / 390,
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: 390,
                                    height: 844,
                                    child: screen,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final params = Uri.base.queryParameters;
    final home = !loaded
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : params.containsKey('board')
        ? board()
        : params.containsKey('screen')
        ? singleScreen(params['screen']!)
        : loggedIn
        ? shell()
        : AuthScreen(
            onLogin: handleAuth,
            cloudMode: supabaseConfigured,
            onForgotPassword: handleForgotPassword,
          );
    return MaterialApp(
      title: 'Agrops',
      debugShowCheckedModeBanner: false,
      theme: agroTheme(),
      navigatorKey: navKey,
      scaffoldMessengerKey: messengerKey,
      home: home,
    );
  }
}
