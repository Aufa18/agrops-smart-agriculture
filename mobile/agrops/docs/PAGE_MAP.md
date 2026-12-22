# AGROPS — Peta Kebutuhan Tampilan per Halaman & Integrasi

Baseline: Application Specification Draft v1.0 · Material 3 · 390×844 · Plus Jakarta Sans
Primary `#1B6B46` · AI accent `#0E9F9F` · Background `#F5F7F6`

## Prinsip integrasi (agar solid, bukan halaman lepas)

1. **Satu sumber data** — `Plant`, `CareTask`, `GrowthLog` dipegang state root
   (`AgropsApp`). Dashboard, Daftar, Detail, Jadwal, Riwayat membaca data yang
   sama; tidak ada angka hardcode yang bisa tidak sinkron.
   - KPI Dashboard = turunan data: total tanaman, jadwal hari ini,
     tanaman "Perlu Perhatian".
   - Checklist Dashboard = task hari ini yang sama dengan tab Jadwal.
   - Centang task di mana pun → status berubah di semua tempat.
2. **Satu design system** — token warna/tipografi/radius di `AgroColors` +
   `ThemeData` Material 3. Semua halaman memakai komponen bersama:
   `StatusBadge`, `PlantThumb`, `SectionHeader`, `AgroCard`, tombol primer/AI.
3. **Navigasi konsisten** — bottom navigation 4 tab (Beranda, Tanaman,
   Jadwal, Profil). AI diakses dari banner Dashboard (sesuai spec).
   Detail/Form/AI/Hasil adalah halaman push di atas shell.
4. **Alur tertutup (closed loop)** — setiap aksi punya tujuan jelas:
   - Tambah/Edit tanaman → tersimpan → kembali ke Daftar/Detail ter-update.
   - Hasil AI → "Simpan ke Data Tanaman" → Form ter-prefill → Detail.
   - Hapus tanaman → dialog konfirmasi (BR-09) → kembali ke Daftar.
   - Logout → kembali ke Login. Login valid → masuk shell.
5. **State wajib tiap halaman** — loading tidak relevan untuk mockup data
   lokal; yang ditampilkan: empty state (pencarian kosong), error state
   (validasi form & login), disabled button (form belum valid).

## Peta per halaman

| ID | Halaman | Kebutuhan tampilan | Data masuk | Aksi keluar / integrasi |
|----|---------|--------------------|------------|--------------------------|
| M01 | Design System | Palette + token, hierarki tipografi, tombol primer/sekunder/AI/disabled, badge Sehat & Perlu Perhatian, text input, empty & error state, ikon SVG (Material Symbols) | Token `AgroColors` | Referensi visual; komponen yang sama dipakai semua halaman |
| M02 | Authentication | Logo, tab Masuk/Daftar, email + password (+nama saat daftar), validasi format email & panjang password, pesan error inline, tombol masuk, link lupa password | Input pengguna | Valid → shell Dashboard; invalid → error state, tetap di halaman |
| M03 | Dashboard | Sapaan + greenhouse aktif, GPS Weather Card (suhu, kelembapan, cuaca, lokasi), KPI (Total Tanaman, Jadwal Hari Ini, Perlu Perhatian), banner AI, preview checklist hari ini | Turunan `plants` + `tasks` | Banner → M09; checklist centang → update M07; KPI perhatian → M04 terfilter |
| M04 | Daftar Tanaman | Search, filter chip blok (Semua/A/B/C), filter kondisi, kartu tanaman (foto, nama, blok, status, jadwal berikutnya), FAB tambah, empty state | `plants`, jadwal terdekat per tanaman | Kartu → M05; FAB → M06 (tambah) |
| M05 | Detail Tanaman | Foto hero, nama, blok, tanggal tanam, koordinat GPS, rekomendasi awal, tab Jadwal/Riwayat/Galeri, aksi edit & hapus | Satu `Plant` + task/log/galeri terkait | Edit → M06 (prefill); hapus → konfirmasi → M04; tab Riwayat → M08 |
| M06 | Form Tanaman | Foto (kamera/galeri), nama, blok (selection), tanggal tanam (date picker), status (selection), catatan, GPS otomatis, tombol Simpan (disabled bila nama kosong) | Kosong / prefill edit / prefill hasil AI | Simpan → data root ter-update → kembali; GPS chip menampilkan koordinat |
| M07 | Jadwal Perawatan | Segmented Hari Ini/Mendatang/Selesai, task: aktivitas (Penyiraman/Pemupukan/Pengecekan), tanaman, waktu, checkbox, indikator notifikasi | `tasks` terfilter status/tanggal | Centang → pindah ke Selesai + KPI Dashboard turun; sinkron dengan checklist M03 |
| M08 | Riwayat Pertumbuhan | Vertical timeline: tanggal, tinggi (cm), catatan kondisi, foto; grafik tinggi sederhana; tombol Tambah Log | `growthLogs` per tanaman | Tambah log → entri baru di timeline + galeri M05 |
| M09 | AI Identification | Tahap capture: area foto, tombol Kamera/Galeri, preview, tombol Identifikasi; tahap hasil: nama umum + latin, disclaimer wajib, rekomendasi siram/cahaya/suhu-kelembapan, tips | Foto pilihan (mock) | Hasil → "Simpan ke Data Tanaman" → M06 prefill nama + catatan rekomendasi |
| M10 | Profile & Settings | Profil staf, pengaturan lokasi greenhouse, toggle notifikasi, info aplikasi, logout | Data pengguna + settings | Toggle notifikasi ↔ indikator M07; logout → M02 |

## Business rules yang terlihat di UI

- BR-01 email valid, BR-02 nama + blok wajib, BR-03 tanggal valid,
  BR-04 status dari pilihan, BR-05 GPS otomatis (chip koordinat),
  BR-06 task selesai berpindah tab, BR-07 disclaimer AI selalu tampil,
  BR-08 hasil AI wajib verifikasi (banner peringatan di hasil),
  BR-09 hapus butuh konfirmasi, BR-10 toggle notifikasi.

## Mode mockup board

Selain aplikasi berjalan normal, kode yang sama punya mode board
(`?board=1` di web / `kBoardMode`) yang me-render kesepuluh artboard
390×844 berdampingan — dipakai untuk screenshot mockup dari render asli
Flutter, bukan gambar tempelan.
