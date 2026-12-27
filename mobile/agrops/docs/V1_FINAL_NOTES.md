# AGROPS v1 Final — Catatan Perubahan & Keterbatasan

Melanjutkan paket v1 murni (`lib/main.dart`, desain Material 3 /
Plus Jakarta Sans / artboard M01–M10 dipertahankan, board mode
`?board=1` dan `?screen=...` tetap berfungsi, ditambah
`?screen=detail-galeri`).

## Yang sekarang fungsional

1. **Kamera & galeri** (`image_picker`): form tanaman, Identifikasi AI,
   tambah/hapus foto dokumentasi di tab Galeri detail, foto log
   pertumbuhan. Foto dikompresi maks 1024px kualitas 72, disimpan
   sebagai data-URI base64 di penyimpanan lokal, tampil kembali
   setelah restart.
2. **GPS** (`geolocator`): ambil koordinat perangkat untuk form
   tanaman (tersimpan per tanaman), dashboard, dan profil. Tidak ada
   fallback kota karangan: izin ditolak / layanan mati menghasilkan
   state "Lokasi belum diatur" (lihat `docs/FIX_LOKASI_IKON.md`).
3. **Cuaca** Open-Meteo tanpa API key dari koordinat greenhouse/GPS:
   suhu, kelembapan, kondisi (weather_code → Bahasa Indonesia),
   prakiraan hujan + peluang, jam pembaruan, label sumber,
   loading/error/retry.
4. **AI Pl@ntNet**: multipart upload foto ke
   `my-api.plantnet.org/v2/identify/all`, kandidat + skor dapat
   dipilih, disclaimer "Hasil Identifikasi AI — Harap verifikasi
   kembali." dipertahankan. API key dari Profil (tersimpan lokal)
   atau `--dart-define=PLANTNET_API_KEY=...`. Tanpa key: mode demo
   berlabel jelas, hasil contoh, foto tetap foto pengguna.
5. **Persistensi** `shared_preferences` (JSON satu kunci
   `agrops_v1_state`): tanaman (CRUD), jadwal perawatan (tambah/
   edit/hapus/centang), riwayat pertumbuhan per tanaman, dokumentasi
   foto, pengaturan notifikasi, akun lokal sederhana (password
   di-hash sederhana, hanya lokal), API key, sesi, lokasi greenhouse.
   Seed contoh hanya saat pertama kali.
6. **Izin platform**: Android INTERNET + ACCESS_FINE/COARSE_LOCATION;
   iOS NSCamera/NSPhotoLibrary/NSLocationWhenInUse dengan deskripsi
   Bahasa Indonesia.

## Keterbatasan jujur

- **AI butuh API key Pl@ntNet** (gratis di my.plantnet.org, kuota
  harian terbatas). Tanpa key hanya mode demo contoh.
- **Open-Meteo tier gratis non-komersial** dan ada batas request;
  saat verifikasi, IP lingkungan build sedang kena batas harian
  ("Daily API request limit exceeded") sehingga kartu cuaca
  menampilkan state error + tombol coba lagi — di perangkat/jaringan
  pengguna normal data tampil. Atribusi sumber ditampilkan di kartu.
- Belum ada backend: data hanya di perangkat (tidak sinkron
  antar-staf), akun hanya lokal, bukan autentikasi server.
- Pengingat notifikasi baru berupa pengaturan tersimpan; belum ada
  notifikasi terjadwal OS.
- Foto base64 di shared_preferences cocok untuk skala kecil;
  untuk produksi besar sebaiknya file storage + backend.
- Rekomendasi perawatan hasil AI bersifat umum (Pl@ntNet hanya
  mengidentifikasi spesies), bukan anjuran dosis spesifik spesies.
