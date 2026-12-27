# Agrops — Flutter

Smart Agriculture & Greenhouse Operations Management.
Material 3 · 390×844 · Plus Jakarta Sans · Bahasa Indonesia.

## Build APK di Windows (urutan lengkap — baca ini dulu)

Tanpa langkah 1–2, aplikasi akan jalan dalam mode lokal/demo, bukan
login Supabase.

1. Salin `config/dev.example.json` menjadi `config/dev.json`, lalu isi
   `SUPABASE_PUBLISHABLE_KEY` dengan publishable key proyek Supabase
   Anda sendiri. Jangan kirim key itu ke chat, dan jangan commit
   `config/dev.json`.
2. Build dari folder proyek:

   ```powershell
   flutter pub get
   flutter build apk --release --dart-define-from-file=config/dev.json
   ```

3. Di HP, uninstall AGROPS lama dulu sebelum install hasil build ini
   (tanda tangan APK lama berbeda, install langsung akan ditolak).
4. Install APK hasil build, lalu cek layar pertama: yang benar adalah
   login Supabase. Kalau yang muncul mode lokal/demo, berarti
   `config/dev.json` belum terbaca — ulangi langkah 1–2.

## Menjalankan untuk pengembangan

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
flutter run -d chrome --dart-define-from-file=config/dev.json
```

Tanpa `--dart-define-from-file=config/dev.json`, aplikasi sengaja
berjalan dalam mode lokal/demo berlabel.

## Server AI terpusat (FastAPI)

API key provider AI kini bisa terpusat di server sendiri (`server/`),
tidak perlu diisi di tiap HP: jalankan server, isi key di
`server/.env` Anda sendiri (jangan tempel secret ke chat), lalu di
aplikasi pilih Profil → Identifikasi AI → **Server AGROPS**, isi Base
URL server dan Tes Koneksi. Mode Pl@ntNet lokal dan Endpoint Kustom
tetap tersedia. Arsitektur, endpoint, deploy Docker, dan keamanan:
`docs/FASTAPI_AI_SERVER.md` dan `server/README.md`.

## Mode mockup & screenshot

Kode yang sama bisa me-render mockup untuk dokumentasi:

- `/?board=1` — 10 artboard (M01–M10) berdampingan, masing-masing 390×844.
- `/?screen=dashboard` — satu halaman penuh. Pilihan: `auth`, `dashboard`,
  `plants`, `detail`, `form`, `schedule`, `growth`, `ai`, `ai-result`,
  `profile`, `design`, `schedule-auto` (jadwal hasil otomatis).

## Fitur utama

- **Pindai** lingkaran hijau di tengah navbar floating pill membuka
  Identifikasi AI (pusatnya sejajar pill, menyatu).
- **Jadwal otomatis sejak scan**: ringkasannya tampil di layar hasil
  identifikasi dan langsung dibuat begitu tanaman hasil scan
  disimpan; edit/tambah/hapus seperti biasa di tab Jadwal.
  Tanaman manual tetap punya toggle; ada juga tombol Buat Jadwal
  Otomatis di layar Jadwal & detail tanaman. Aturan per kategori
  ada di `docs/FIX_AUTOSCHEDULE_SCAN.md`, perbaikan navbar/card
  di `docs/FIX_MAIN_PILL_AUTOSCAN.md`.
- Tombol **Simpan** hilang diganti **Tersimpan** setelah tersimpan,
  muncul lagi bila isian diubah.

## Struktur

Semua UI ada di `lib/main.dart`, terorganisasi per modul:

| Modul | Widget |
|-------|--------|
| M01 Design System | `DesignSystemScreen`, `AgroColors`, `agroTheme()` |
| M02 Authentication | `AuthScreen` |
| M03 Dashboard | `DashboardScreen` |
| M04 Daftar Tanaman | `PlantListScreen` |
| M05 Detail Tanaman | `PlantDetailScreen` |
| M06 Form Tanaman | `PlantFormScreen` |
| M07 Jadwal Perawatan | `ScheduleScreen` |
| M08 Riwayat Pertumbuhan | `GrowthScreen` |
| M09 AI Identification | `AiCaptureScreen`, `AiResultScreen` |
| M10 Profile & Settings | `ProfileScreen` |

Integrasi: data `Plant`/`CareTask` dipegang state root (`AgropsApp`),
sehingga KPI dashboard, checklist, daftar, detail, dan jadwal selalu
sinkron. Hasil AI mengalir ke form tanaman ter-prefill, lalu tersimpan
ke daftar. Lihat `docs/PAGE_MAP.md` untuk peta kebutuhan per halaman.

## v1 Final — fungsional (No. 7 Smart Agriculture)

`lib/main.dart` kini aplikasi fungsional, bukan mockup statis:

- **Kamera & galeri sungguhan** (`image_picker`): foto form tanaman,
  Identifikasi AI, dokumentasi tab Galeri, dan log pertumbuhan.
  Foto dikompresi (maks 1024px) dan tersimpan lokal sebagai base64.
- **GPS sungguhan** (`geolocator`): koordinat per tanaman, dashboard,
  dan profil. Tidak ada kota/koordinat karangan: bila lokasi belum
  diatur, dashboard menampilkan state "Lokasi belum diatur" dengan
  tombol **Ambil dari GPS** dan **Isi Manual**; nama & lokasi
  greenhouse dapat diedit di Profil (mode Supabase tersimpan ke
  `greenhouses.name/latitude/longitude`, update khusus owner).
  Nama tempat berasal dari reverse geocoding BigDataCloud (gratis,
  tanpa key); bila gagal, yang tampil koordinat saja.
- **Cuaca sungguhan**: Open-Meteo (tanpa API key) berdasarkan koordinat
  greenhouse/GPS — suhu, kelembapan, kondisi Bahasa Indonesia, prakiraan
  hujan, label sumber, state loading/error/retry.
- **AI identifikasi**: Pl@ntNet API (upload multipart, kandidat + skor).
  Isi API key lewat Profil → *API Key Pl@ntNet* (tersimpan lokal) atau
  saat build: `flutter run --dart-define=PLANTNET_API_KEY=xxxx`.
  Daftar key gratis di https://my.plantnet.org. Tanpa key, aplikasi
  berjalan dalam **mode demo berlabel jelas** (hasil contoh, bukan AI
  nyata; foto tetap foto pengguna).
- **Persistensi lokal** (`shared_preferences`, JSON): tanaman, jadwal
  (CRUD), riwayat pertumbuhan, dokumentasi foto, notifikasi, akun lokal
  sederhana, API key, sesi login. Data contoh hanya di-seed pertama kali.

Izin platform sudah dideklarasikan: Android `INTERNET`,
`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`; iOS kamera, galeri,
dan lokasi saat digunakan (deskripsi Bahasa Indonesia).

Akun: login pertama membuat akun lokal di perangkat (demo terisi:
`ayyasy@agrops.id`); login berikutnya harus cocok, atau daftar akun baru.

Keterbatasan jujur: belum ada backend/sinkronisasi antar-perangkat;
Open-Meteo tier gratis untuk non-komersial; Pl@ntNet butuh API key dan
kuotanya terbatas; notifikasi adalah pengaturan tersimpan (belum ada
penjadwalan notifikasi OS). Lihat `docs/V1_FINAL_NOTES.md`.

## Versi 2 (desain ulang dari pemetaan kebutuhan)

`lib/main_v2.dart` adalah desain v2 yang tidak terikat spec v1:
antrean rute Hari Ini, denah Blok, pindai sebagai aksi primer, catat cepat.
Jalankan dengan `flutter run -t lib/main_v2.dart`.
Pemetaan kebutuhannya ada di `docs/V2_NEEDS_MAP.md`.
