# AGROPS — Catatan Integrasi Supabase

Aplikasi v1 (`lib/main.dart` + `lib/agrops_supabase.dart`) tersambung ke
proyek Supabase hosted `agrops` (region eu-west-2/London). Skema, RLS,
bucket privat `plant-photos` (10 MiB, PNG/JPEG/WebP), dan konfigurasi
Auth (redirect `id.agrops.agrops://login-callback/`, password minimum 8,
konfirmasi email aktif) sudah diterapkan sebelumnya lewat migration
`supabase/migrations/20261222114917_initial_agrops_schema.sql` dan
`20261222115043_plant_photos_bucket_limits.sql`.

## Menjalankan

Konfigurasi datang dari dart-define, bukan hardcode:

```bash
cp config/dev.example.json config/dev.json   # isi publishable key asli
flutter run --dart-define-from-file=config/dev.json
flutter build web --release --dart-define-from-file=config/dev.json
```

`config/dev.json` ter-gitignore dan tidak ikut zip. Publishable key
memang tertanam di aplikasi; yang melindungi data adalah RLS.
Jangan pernah menaruh secret/service-role key atau password database
di aplikasi.

Tanpa kedua define (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`),
aplikasi berjalan persis seperti v1 final dalam **mode lokal/demo**
berlabel jelas di layar login: akun lokal, data contoh, base64 foto.

## Auth & greenhouse

- Daftar: email + password (min. 8) + nama. Konfirmasi email aktif,
  jadi setelah daftar pengguna harus klik link di email (termasuk cek
  folder spam) lalu masuk. Layar login menampilkan keadaan ini.
- Masuk/keluar/reset password memakai Supabase Auth; sesi dipulihkan
  saat aplikasi dibuka. Deep link `id.agrops.agrops://login-callback/`
  terdaftar di AndroidManifest dan Info.plist iOS.
- Saat pertama masuk: baris `profiles` dibuat/diperbarui. Bila belum
  anggota greenhouse mana pun, aplikasi membuat greenhouse
  (nama dari data lokal pengguna, default "Greenhouse Saya", dapat
  diedit di Profil; koordinat dari GPS/manual bila sudah diatur,
  selain itu kosong) dan mendaftarkan
  pengguna sebagai `owner`. Greenhouse baru mulai **kosong** — data
  contoh tidak ikut.
- Profil menampilkan nama greenhouse, peran, ID Greenhouse, dan ID
  Pengguna (bisa disalin), status sinkronisasi, tombol Sinkronkan
  Sekarang, form gabung greenhouse lain pakai ID, dan khusus owner
  form tambah anggota pakai ID Pengguna staf.

## Data lama di perangkat

Data lokal v1 (`agrops_v1_state`) **tidak diimpor otomatis** dan tidak
dihapus: ia tetap utuh untuk mode lokal, dan mode cloud memakai cache
terpisah per pengguna (`agrops_supabase_cache_<userId>`). Pengaturan
bersama (notifikasi, API key Pl@ntNet, lokasi) diperbarui di kedua
mode tanpa menimpa data tanaman lokal.

## Sinkronisasi

- Saat masuk/sesi dipulihkan: cache terakhir ditampilkan dulu, lalu
  data ditarik dari Supabase (`plants`, `care_tasks`, `growth_logs`,
  `plant_photos`, `ai_identifications`) untuk greenhouse aktif.
- Setiap tambah/edit/hapus/centang di UI langsung dikirim (upsert /
  delete). Foto baru diunggah ke bucket privat
  `plant-photos` dengan path `<greenhouse_id>/<plant_id>/<uuid>.jpg`
  (foto AI: `<greenhouse_id>/ai-identifications/<uuid>.jpg`), path
  disimpan di `plants.photo_path` / `plant_photos.storage_path` /
  `growth_logs.photo_path` / `ai_identifications.photo_path`, dan
  ditampilkan lewat signed URL berumur 7 hari. Foto baru tidak lagi
  disimpan base64 saat masuk mode cloud.
- Hasil identifikasi AI (termasuk mode demo Pl@ntNet, ditandai
  `"demo": true` di JSON kandidat) dicatat ke `ai_identifications`.
  Belum ada layar daftar riwayat identifikasi; datanya ditarik saat
  sinkron tetapi tidak ditampilkan.
- Kegagalan kirim tidak disembunyikan: banner status di atas layar
  menampilkan error + tombol Coba Lagi, perubahan tetap di cache
  perangkat, penghapusan yang belum terkirim diantrekan. Sinkron
  manual mengirim perubahan lokal (upsert + antrean hapus) lalu
  menarik data terbaru.
- Konflik antar-staf: **last-write-wins per baris**, tanpa merge
  field. Belum ada Realtime; staf lain melihat perubahan setelah
  membuka aplikasi / sinkron manual.
- Jadwal: form v1 (Hari ini/Mendatang + jam) dipetakan ke
  `scheduled_at` (Mendatang = besok). Mengedit jadwal lama yang
  tanggalnya lebih jauh akan memindahkannya ke hari ini/besok sesuai
  pilihan form.
- Cuaca Open-Meteo dan Pl@ntNet tidak berubah; API key Pl@ntNet
  tetap dari Profil (mode demo berlabel bila kosong).

## Perbaikan RLS bootstrap (sudah diterapkan)

Simulasi dua pengguna menemukan bootstrap owner pertama dan gabung
sendiri pakai ID greenhouse ditolak policy insert
`greenhouse_members` (subquery kepemilikan tunduk policy baca
greenhouses yang hanya untuk anggota). Sudah diperbaiki lewat
migration `20261222120804_fix_greenhouse_member_bootstrap.sql`:
fungsi `is_greenhouse_creator` security-definer + policy insert baru
(pembuat jadi owner pertama, owner boleh menambah anggota, siapa pun
yang tahu ID greenhouse boleh gabung sendiri sebagai staff — ID
adalah UUID acak sehingga memilikinya setara undangan). Diverifikasi
ulang dengan simulasi tiga pengguna dalam transaksi rollback:
bootstrap owner OK, gabung sendiri OK, non-anggota tetap membaca
0 baris dan ditolak menulis tanaman/foto; tidak ada data simulasi
yang persisten.

## Identifikasi AI fleksibel

Profil → Identifikasi AI punya dua mode:

- **Pl@ntNet** — perilaku lama, API key dari my.plantnet.org.
- **Endpoint Kustom** — provider kompatibel OpenAI mana pun. Isi
  base URL (mis. `https://api.openai.com/v1`,
  `https://openrouter.ai/api/v1`, `https://api.groq.com/openai/v1`,
  atau lokal `http://localhost:11434/v1` untuk Ollama,
  `http://localhost:1234/v1` untuk LM Studio), API key bila perlu
  (boleh kosong untuk lokal), lalu **Tes & Ambil Daftar Model**:
  aplikasi memanggil `GET {baseUrl}/models`, menampilkan daftar
  model yang dikembalikan server (bisa dicari), dan model terpilih
  tersimpan. Nama model juga bisa diketik manual bila daftar gagal
  diambil. Identifikasi memakai `POST {baseUrl}/chat/completions`
  dengan foto sebagai data URI; model **harus mendukung gambar
  (vision)**. Hasil diminta sebagai JSON kandidat + catatan
  perawatan Bahasa Indonesia, dicatat ke `ai_identifications`
  beserta label provider/model. Kegagalan (HTTP, jaringan, JSON
  rusak, model tanpa vision) ditampilkan apa adanya — hasil tidak
  pernah dikarang. Tanpa konfigurasi, mode demo berlabel tetap
  berjalan. Semua pengaturan AI dan API key hanya tersimpan lokal
  di perangkat, tidak disinkronkan ke Supabase.

## Signing release Android

`android/app/build.gradle.kts` memakai `android/key.properties` +
keystore bila ada, dan fallback ke debug signing bila tidak ada
(APK fallback tidak layak distribusi/Play Store). Membuat keystore
release (sekali, simpan file + password-nya di tempat aman — hilang
berarti tidak bisa update aplikasi yang sama):

```bash
keytool -genkeypair -v -keystore android/agrops-release.jks \
  -alias agrops -keyalg RSA -keysize 2048 -validity 10000
cp android/key.properties.example android/key.properties
# isi password di android/key.properties (ter-gitignore, jangan commit)
flutter build apk --release --dart-define-from-file=config/dev.json
```

Build yang diserahkan bersama catatan ini masih **debug-signed**
karena keystore release belum dibuat.

## APK

`agrops_v1_release_debug_signed.apk` (54,5 MB, arm64-v8a saja,
minSdk 24, targetSdk 36, versi 1.0.0+1) adalah build release
debug-signed untuk pengujian, bukan untuk distribusi/Play Store.
Konfigurasi Supabase dari `config/dev.json` tertanam sebagai
dart-define saat kompilasi AOT; tanpa define itu aplikasi jatuh ke
mode lokal/demo. Label aplikasi "AGROPS" dengan ikon daun hijau
brand.

Catatan build jujur: di VM ini Gradle tidak bisa berjalan (daemon
Gradle memakai koneksi loopback yang dicegat kebijakan jaringan VM
dan egress Java terblokir), jadi APK ini dirakit dengan pipeline
manual setara memakai tool resmi: `flutter assemble` untuk AOT
release + aset, lalu aapt2 (resource/manifest), kotlinc/javac
(sumber aplikasi + plugin), d8 (dex), zipalign, dan apksigner
(debug key). Di mesin normal, jalur standarnya tetap
`flutter build apk --release --dart-define-from-file=config/dev.json`
setelah `android/key.properties` diisi untuk signing release.
APK sudah diinspeksi dengan aapt/apksigner (label, versi, izin,
native-code arm64-v8a, sertifikat CN=Android Debug), tetapi belum
diuji di perangkat fisik — uji pertama: install, daftar +
konfirmasi email, buat greenhouse, tambah tanaman + foto,
identifikasi AI.

## Keterbatasan jujur

- Belum diuji di perangkat fisik Android/iOS; APK release
  debug-signed (arm64 saja, pipeline manual karena Gradle terblokir
  di VM ini) sudah dibangun dan diinspeksi (label, versi, izin,
  sertifikat), verifikasi lain berupa analyze, unit/widget/golden
  test, build web release, dan simulasi RLS yang di-rollback.
- Konfirmasi email wajib untuk akun baru; tanpa klik link, tidak
  bisa masuk.
- Notifikasi pengingat masih pengaturan tersimpan, belum terjadwal
  di OS. Realtime dan Edge Function Pl@ntNet belum ada.
- Signed URL foto berumur 7 hari; cache lama yang dibuka offline
  lebih lama dari itu menampilkan placeholder sampai sinkron lagi.
- Menghapus tanaman menghapus baris dan foto galeri yang diketahui
  aplikasi; objek storage lain di folder tanaman (mis. foto log)
  bisa tertinggal sebagai yatim di bucket.
