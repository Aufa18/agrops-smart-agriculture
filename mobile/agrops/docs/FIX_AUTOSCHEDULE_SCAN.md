# Perbaikan: Auto Schedule, Pindai di Navbar, Tombol Simpan, Ikon Edit

## 1. Jadwal perawatan otomatis

Generator murni `generateAutoTasks` di `lib/main.dart` membuat jadwal
14 hari ke depan dari kategori tanaman (deteksi nama umum/latin),
umur, dan status:

| Kategori | Penyiraman | Pemupukan | Pengecekan |
| --- | --- | --- | --- |
| Buah (tomat, cabai, paprika, terong) | tiap hari 07.00 | hari ke-3 & 10, 08.00 | tiap 3 hari 09.30 |
| Daun (selada, bayam, pakcoy, kangkung) | tiap hari 07.00 | hari ke-4 & 11, 08.00 | tiap 2 hari 09.30 |
| Stroberi | tiap hari 07.00 | mingguan (hari ke-7 & 14) | tiap 2 hari 09.30 |
| Mentimun | tiap hari 07.00 + sore 16.00 selang-seling | hari ke-3 & 10 | tiap 3 hari 09.30 |
| Umum | tiap 2 hari 07.00 | mingguan | tiap 3 hari 09.30 |

- Tanaman muda (< 14 hari): penyiraman jadi tiap hari.
- Status **Perlu Perhatian**: pengecekan tiap hari 09.30.
- Tugas yang waktunya sudah lewat hari ini tidak dibuat.
- **Anti-duplikat**: kunci tanaman + aktivitas + tanggal + jam;
  menjalankan generator dua kali tidak menggandakan tugas.
- Pemicu: toggle **Buat jadwal otomatis** (default aktif, dengan
  ringkasan rencana) di form tanaman baru dan form dari hasil AI;
  tombol **Buat Jadwal Otomatis** di layar Jadwal (pilih tanaman +
  ringkasan sebelum dibuat) dan di tab Jadwal detail tanaman.
- Tugas otomatis ditandai chip **Otomatis** di daftar. Penanda ini
  tersimpan lokal/cache; tabel `care_tasks` di Supabase tidak punya
  kolom penanda dan skema hosted tidak diubah, jadi setelah tarik
  ulang dari server chip-nya bisa hilang (tugasnya tetap ada).
- Tugas tersimpan lokal dan disinkronkan ke Supabase seperti tugas
  manual (tanaman di-upsert dulu, lalu tugasnya).

## 2. Pindai di navbar tengah bawah

Bottom navigation sekarang: **Beranda, Tanaman, [Pindai], Jadwal,
Profil**. Pindai adalah tombol terangkat (FAB docked, ikon scan,
label "Pindai") di tengah sebagai aksi utama, membuka layar
Identifikasi AI. Pindai bukan tab: state tab aktif tetap pada
halaman asal. Banner AI di dashboard tetap berfungsi. FAB
"+ Tanaman" lama di tab Tanaman dihapus (tombol + di header daftar
tanaman tetap ada) agar tidak berebut dengan Pindai. Padding bawah
daftar ditambah supaya konten tidak tertutup tombol tengah.
Mode board (`?board=1`) dan screen (`?screen=...`) tetap jalan.

## 3. Tombol Simpan hilang ketika tersimpan

Komponen `SaveButtonOrSaved`: bila tidak ada perubahan belum
tersimpan, tombol Simpan hilang diganti indikator **Tersimpan ✓**;
muncul lagi hanya bila isian diubah (dirty tracking per form).
Berlaku di:

- Form edit tanaman (tetap di form setelah simpan; hasil
  dikembalikan saat kembali). Form tambah baru tetap menavigasi
  pergi setelah simpan, dengan penjaga anti double-submit.
- Nama greenhouse, API Key Pl@ntNet, pengaturan AI (mode, base URL,
  key kustom, model) di Profil. Mengganti mode/memilih model tidak
  lagi menyimpan diam-diam — tombol Simpan muncul.
- Dialog edit nama pengguna dan dialog lokasi manual.
- Sheet tambah/edit jadwal dan sheet tambah/edit log pertumbuhan
  (setelah simpan bisa ditutup; mengubah isian memunculkan lagi
  tombol Simpan).
- Tombol "Simpan ke Data Tanaman" hasil AI: anti double-submit.

## 4. Audit ikon edit

| Ikon edit | Lokasi | Tujuan | Status |
| --- | --- | --- | --- |
| Pensil (glass) | Detail tanaman | Form Edit Tanaman | Berfungsi, hasil terlihat di detail + sinkron |
| Pensil | Kartu daftar tanaman (baru) | Form Edit Tanaman | Berfungsi |
| Pensil | Profil (header) | Dialog Edit Nama Pengguna | Berfungsi |
| Pensil | Field nama greenhouse (baru) | Fokus + seleksi teks nama | Berfungsi |
| Edit lokasi | Dashboard, Profil, form tanaman | Dialog koordinat manual | Berfungsi |
| Pensil | Baris jadwal (baru, eksplisit) | Sheet Edit Jadwal | Berfungsi, tersimpan lokal + Supabase |
| Pensil | Log riwayat di detail (baru) | Sheet Edit Log Pertumbuhan | Berfungsi, tersimpan lokal + Supabase |
| Pensil | Linimasa Riwayat Pertumbuhan (baru) | Sheet Edit Log Pertumbuhan | Berfungsi |
| Pensil | Foto dokumentasi galeri (baru) | Ganti foto (kamera/galeri) | Berfungsi; mode Supabase unggah baru + hapus lama |

Widget test mengetuk ikon edit detail, daftar tanaman, jadwal, dan
profil lalu membuktikan form/dialog edit terbuka dan perubahan
tersimpan (`test/auto_schedule_test.dart`).
