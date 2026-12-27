# Perbaikan: Hardcode Lokasi & Ikon Seolah Tombol

Dua keluhan pengguna: (1) nama kota/koordinat fallback ter-hardcode,
(2) banyak ikon terlihat seperti tombol aktif padahal tidak berfungsi.
Pencarian nama kota lama di `lib/`, `docs/`, dan README kini bersih,
dan tidak ada lagi
`onPressed: () {}` / `onTap: () {}` di `lib/main.dart` maupun
`lib/main_v2.dart`.

## 1. Lokasi tidak lagi karangan

- Konstanta fallback kota/koordinat dihapus. `LocationResult` kini
  berkoordinat nullable: gagal GPS = tidak ada koordinat, bukan kota lain.
- Nama greenhouse berasal dari data pengguna: mode lokal tersimpan di
  perangkat (default "Greenhouse Saya"), mode Supabase dari kolom
  `greenhouses.name`. Keduanya dapat diedit di Profil → Greenhouse.
  Bootstrap greenhouse baru memakai nama lokal pengguna, bukan nama kota.
- Koordinat greenhouse dari GPS perangkat, isi manual (dialog
  latitude/longitude tervalidasi), atau kolom
  `greenhouses.latitude/longitude` yang sudah ada. Update ke Supabase
  mengikuti RLS yang ada (khusus owner); kegagalan dilaporkan jujur dan
  data tetap tersimpan di perangkat. Skema hosted tidak diubah.
- Belum ada koordinat → kartu cuaca dashboard menampilkan state
  "Lokasi belum diatur" dengan tombol aktif **Ambil dari GPS** dan
  **Isi Manual**; cuaca tidak menampilkan data tempat lain. Profil
  menampilkan state yang sama.
- Nama tempat dari reverse geocoding BigDataCloud
  (`api.bigdatacloud.net/data/reverse-geocode-client`, gratis tanpa
  key, `localityLanguage=id`). Gagal → tampil koordinat saja.
- Koordinat tanaman nullable: form/detail menampilkan "Belum diambil"
  sampai GPS/manual diisi; tidak diisi koordinat greenhouse diam-diam.
- Migrasi data lama: koordinat fallback karangan versi sebelumnya
  (ditandai `locationIsFallback` di penyimpanan lokal, atau persis
  koordinat lama di baris Supabase/cache/tanaman) dianggap belum
  diatur. Nama greenhouse lama di Supabase tidak diubah otomatis —
  pengguna dapat menggantinya di Profil.
- v2: teks kota/koordinat contoh diganti "Greenhouse Saya" /
  "Lokasi belum diatur".

## 2. Audit ikon — temuan & tindakan

Prinsip: elemen yang terlihat seperti tombol harus berfungsi; sisanya
diubah polos (tanpa lingkaran/kotak berwarna, tanpa chevron, tanpa pill).

### v1 (`lib/main.dart`) — difungsikan

| Temuan | Tindakan |
|---|---|
| Ikon notifikasi dashboard (`onPressed` kosong, titik merah selalu tampil) | Membuka panel notifikasi: jadwal hari ini belum selesai + tanaman perlu perhatian; item membuka Jadwal/detail. Titik merah hanya bila ada isi. |
| Avatar + baris lokasi di header dashboard | Ketuk membuka Profil (atur nama/lokasi greenhouse). Inisial dari nama pengguna. |
| Ikon cuaca dalam lingkaran | Tombol refresh cuaca sungguhan (tooltip "Perbarui cuaca", spinner saat memuat). |
| Chip cuaca (kelembapan/koordinat/sumber) menyerupai chip tombol | Menjadi info polos ikon kecil + teks; aksi lokasi lewat tombol berlabel "Perbarui GPS" / "Atur Lokasi". |
| KPI "Total Tanaman" tidak bisa diketuk (dua KPI lain bisa) | Ketuk membuka daftar Tanaman (filter Semua). |
| Banner AI (hanya tombol Scan yang aktif, ikon dalam lingkaran putih) | Seluruh banner diketuk membuka Identifikasi AI; ikon polos. |
| Ikon edit profil (`onPressed` kosong) | Dialog edit nama pengguna; tersimpan lokal + `profiles.display_name` di mode Supabase. |
| Baris "Bantuan" ber-chevron tanpa aksi | Membuka dialog Panduan Staf Greenhouse. |
| Tombol contoh Design System (primer/sekunder/AI) kosong | Menampilkan SnackBar contoh ditekan. Tombol "Disabled" tetap disabled berlabel jelas. |
| FAB board M04 kosong | Memanggil tambah tanaman sungguhan. |
| Pill "ketuk untuk foto" di layar AI | Seluruh pill diketuk membuka kamera. |
| Foto galeri detail tidak bisa diketuk | Ketuk membuka pratinjau foto besar. |
| Pencarian tanaman tanpa tombol hapus | Muncul tombol × untuk menghapus kata kunci. |
| Edit/hapus detail tampil walau callback tidak ada (board/single) | Disembunyikan bila tidak ada aksi; tombol Riwayat Lengkap sama. |

### v1 — dijadikan polos (informasional)

- Ikon aktivitas `TaskTile` (kotak berwarna) → ikon polos; centang tetap tombol.
- Baris pengaturan Profil: ikon dalam kotak → ikon polos. "Bahasa" dan
  "Tema" kehilangan chevron, subjudul jujur "(bahasa aplikasi saat ini)" /
  "(tetap)".
- Badge peran anggota (Chip) → teks polos.
- Pill "Blok X · N tanaman" dan pill blok di detail → teks polos.
- Chip tinggi pertumbuhan → teks polos.
- Badge skor AI kehilangan ikon; tetap label skor.
- Ikon rekomendasi perawatan AI (kotak) → ikon polos.
- Empty state Tanaman/Jadwal dan kartu state Design System: lingkaran
  berwarna → ikon polos abu.
- StatusBadge, ikon prefix input, ikon tab/filter/jadwal/edit/hapus/
  kamera/galeri/GPS/salin/sinkron: sudah berfungsi atau label status
  yang jelas, dipertahankan.

### v2 (`lib/main_v2.dart`) — difungsikan / dipolosi

| Temuan | Tindakan |
|---|---|
| Menu `more_horiz` detail bed kosong | Bottom sheet: Jadwalkan perawatan / Catat pertumbuhan. |
| "Bukan ini — cari manual" kosong | Dialog nama manual + konfirmasi tercatat. |
| Kotak foto Catat Cepat kosong | Toggle terlampir (ikon centang + label "Terlampir"). |
| Tombol + Tanaman kosong | Dialog tambah bed + konfirmasi (jujur: mockup, belum tersimpan). |
| "Tambah tugas terjadwal" kosong | Dialog kegiatan + konfirmasi (jujur: mockup). |
| Ikon flip kamera dekoratif | Tombol ganti kamera depan/belakang (ikon berubah). |
| Thumbnail galeri layar pindai dekoratif | Ketuk membuka hasil pindai. |
| Semua baris Profil ber-chevron tanpa aksi | Chevron dihapus; hanya "Panduan staf" & "Tentang" yang ber-chevron dan membuka dialog. Switch pengingat/offline tetap berfungsi. |
| Tombol Keluar kosong | Pesan jujur: mockup v2 tidak memakai sesi login. |

## Verifikasi

- `flutter analyze` tanpa error (hanya info lint lama).
- `flutter test` lulus, termasuk test baru: dashboard tanpa koordinat
  menampilkan "Lokasi belum diatur" + tombol GPS/manual, tidak ada
  teks kota hardcode di dashboard/profil, parsing nama tempat
  reverse-geocoding, dan migrasi koordinat fallback lama.
- Build web release `--no-web-resources-cdn` sukses; screenshot render
  asli dashboard + profil (`screenshots/agrops_v1fix_*.png`).
