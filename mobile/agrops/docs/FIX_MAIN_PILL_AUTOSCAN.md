# Perbaikan main: floating pill, auto schedule sejak scan, card/pill/teks

Semua perubahan di `lib/main.dart` (v1 + Supabase). `lib/main_v2.dart`
tidak disentuh.

## Navbar floating pill + main action turun

- Navbar jadi pill melayang (margin 12, radius penuh, putih, border
  hairline, shadow lembut), bukan lagi bar menempel + FAB docked.
- Tombol Pindai lingkaran hijau `#1B6B46` diameter 74px, pusat
  vertikal sejajar pusat pill 68px (menonjol ±3px) — menyatu,
  tidak terangkat tinggi. Ring putih 3px, ikon scan putih.
- Item aktif: indikator pill hijau lembut di belakang ikon+label.
  Label Beranda/Tanaman/Jadwal/Profil utuh (FittedBox scaleDown).
- Konten tidak tertutup (navbar `bottomNavigationBar`, ruang
  dipesan otomatis; padding bawah daftar disesuaikan), safe area
  dihormati, Pindai membuka Identifikasi AI dan bukan tab.

## Auto schedule sejak scan

- Layar Hasil Identifikasi menampilkan kartu "Jadwal Otomatis
  Sejak Scan": kategori tanaman + ringkasan rencana 14 hari
  (jumlah penyiraman/pemupukan/pengecekan) sebelum disimpan.
- Begitu tanaman hasil scan disimpan, jadwal otomatis langsung
  dibuat (tanpa toggle): form dari AI menampilkan status aktif
  terkunci, bukan switch. Pemberitahuan menyebut jumlah tugas
  dibuat dan mengarahkan edit/tambah ke tab Jadwal.
- Generator kategori + anti-duplikat yang sama; tersinkron
  Supabase. Tanaman tambah manual tetap punya toggle opsi.
- Tab Jadwal edit/tambah seperti biasa: tambah manual, edit
  (termasuk tugas otomatis), hapus, centang. Sheet edit kini
  punya pemilih **Tanggal** — sebelumnya mengedit tugas mendatang
  menggeser tanggalnya jadi besok; sekarang tanggal pilihan user
  dihormati dan penanda `auto`/`plantId` dipertahankan saat
  sinkron. Tombol simpan hilang jadi "Tersimpan" setelah berhasil
  dan muncul lagi bila isian diubah.

## Card, pill, isi teks

- `AgroCard` radius 20, padding 18, shadow sangat lembut.
- Tombol elevated/outlined jadi pill penuh; input radius 16;
  radius kotak kecil (6–14) dilunakkan menyeluruh (10–18).
- Pill/chip (status, Otomatis, skor AI, filter, segmented
  Jadwal/Riwayat/Galeri, indikator navbar) bentuk pill penuh,
  padding cukup, teks tengah vertikal, tidak terpotong.
- Teks tombol dua kolom tidak lagi membungkus jelek
  ("Ambil GPS", "Otomatis", "Tambah Manual" satu baris);
  KPI dashboard sama tinggi; lokasi header membungkus rapi
  alih-alih terpotong; line-height body dipernyaman.
- Indikator "Tersimpan" tidak lagi dobel centang.

## Verifikasi

- `flutter analyze lib/main.dart`: tanpa error (12 info lint lama).
- `flutter test`: 47/47 lulus, termasuk test baru
  `test/main_pill_autoscan_test.dart` (navbar pill + label utuh +
  Pindai berfungsi, ringkasan sejak scan, edit/tambah jadwal +
  tanggal tidak bergeser + tombol simpan hilang). Golden
  diperbarui karena layout berubah sah.
- Build web release `--no-web-resources-cdn` sukses; screenshot
  render asli diperiksa visual dan diiterasi (label navbar dan
  tombol sempat terpotong pada render pertama, lalu diperbaiki).
