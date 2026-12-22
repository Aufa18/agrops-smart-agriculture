# AGROPS v2 — Pemetaan Kebutuhan dari Nol

Spec v1 disimpan sebagai referensi fungsional saja. Keputusan desain v2
diturunkan dari pekerjaan staf greenhouse, bukan dari daftar komponen spec.

## Konteks kerja yang menentukan desain

- Staf berjalan antar-blok, sering satu tangan, tangan basah/kotor,
  cahaya terang. Target sentuh besar, kontras tinggi, sedikit ketikan.
- Pekerjaan bersifat rute: tugas dikerjakan berurutan per blok, bukan
  per kategori. Urutan tampil = urutan jalan.
- Yang penting bukan ringkasan vanity (total tanaman), tapi pengecualian:
  bed mana yang bermasalah dan tugas apa yang berikutnya.
- Greenhouse itu spasial. Kode bed (A1, B3, C2) adalah alamat utama;
  nama tanaman sekunder.
- Kamera adalah alat kerja (identifikasi + dokumentasi), jadi pindai
  adalah aksi primer, bukan banner promosi.
- Pencatatan harus < 30 detik: stepper dan chip, bukan form panjang.

## Pekerjaan (jobs) → layar

| Job staf | Layar v2 | Keputusan |
|---|---|---|
| "Sekarang saya kerjakan apa, di mana?" | Hari Ini | Antrean tugas per rute blok, centang satu ketuk, pengecualian di atas, kondisi lingkungan satu baris |
| "Blok ini kondisinya bagaimana?" | Blok | Denah bed top-down yang bisa diketuk + daftar bed + kondisi per blok |
| "Bed ini riwayat & tugasnya apa?" | Detail Bed | Satu halaman scroll (tanpa tab), fakta sebagai tabel, linimasa, aksi lengket di bawah |
| "Tanaman ini apa?" | Pindai → Hasil | Kamera full-bleed, hasil sebagai pilihan kandidat dengan skor, bukan satu jawaban mutlak |
| "Catat pertumbuhan sekarang" | Catat Cepat | Stepper tinggi, chip kondisi, foto opsional, simpan satu ketuk |
| "Cari bed/tanaman tertentu" | Tanaman | Indeks padat tergrup per blok, tanpa foto stok, status sebagai titik + teks |
| "Minggu ini beban kerja bagaimana?" | Rencana | Strip 7 hari + agenda dengan gutter waktu |
| "Atur greenhouse & akun" | Profil | Daftar pengaturan polos, tanpa header dekoratif |

Navigasi bawah: Hari Ini · Blok · [Pindai] · Tanaman · Rencana.
Profil diakses dari avatar. Login tidak jadi artboard — staf yang sudah
masuk tidak melihatnya setiap hari.

## Bahasa visual (unslop)

Referensi umum modern: ketegasan Linear, ketenangan Things, kejelasan
Apple HIG, kepadatan alat kerja lapangan (mis. aplikasi logistik/ritel).

- Tanpa gradien, tanpa kartu KPI, tanpa ikon di dalam lingkaran warna,
  tanpa banner promosi, tanpa radius besar di semua elemen.
- Kertas hangat `#F7F6F1`, tinta `#191C19`, garis rambut `#E4E2D9`,
  satu aksen hijau hutan `#205C40`, amber/merah hanya untuk status.
- Inter, judul rapat (letter-spacing negatif), label mikro kapital,
  angka tabular. Radius kecil 10–12. Bayangan hampir tidak ada.
- Foto hanya saat informatif (detail, pindai). Daftar memakai kode bed,
  titik status, dan teks — data di atas dekorasi.
- Ikon outlined konsisten, selalu mendampingi label teks, tidak pernah
  berdiri sendiri untuk aksi penting.
