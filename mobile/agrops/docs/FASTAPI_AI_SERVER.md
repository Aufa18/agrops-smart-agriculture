# Server AI AGROPS (FastAPI) — API Key Terpusat

Dokumen ini menjelaskan revisi AGROPS agar API key provider AI
(Pl@ntNet dan/atau provider kompatibel OpenAI) hanya ada di server
milik pemilik greenhouse, tidak perlu diisi di tiap HP staf.

## Arsitektur

```text
HP staf (Flutter, lib/main.dart)
  │  POST /v1/ai/identify  (foto multipart)
  │  Authorization: Bearer <access token Supabase>
  ▼
Server AGROPS (FastAPI, folder server/)
  │  validasi token Supabase (JWKS / JWT secret)
  │  rate limit, batas ukuran & tipe gambar
  ├──► Pl@ntNet API        (PLANTNET_API_KEY di server)
  └──► Provider OpenAI-compatible (AI_BASE_URL + AI_API_KEY di server)
  │
  ▼
Respons ternormalisasi: { provider, model, candidates[] }
```

Aplikasi hanya menyimpan **Base URL server** dan pilihan
provider/model di perangkat. Key provider tidak pernah dikirim ke HP
dan tidak muncul di respons server.

Mode lama tetap tersedia di Profil → Identifikasi AI:

1. **Server AGROPS (FastAPI)** — mode terpusat (dokumen ini).
2. **Pl@ntNet** — key lokal di HP (cara lama).
3. **Endpoint Kustom** — base URL + key lokal (cara lama).
4. Tanpa konfigurasi apa pun: **mode demo** berlabel jelas.

## Endpoint server

| Method | Path | Auth | Fungsi |
|--------|------|------|--------|
| GET | `/health` | — | Cek server hidup |
| GET | `/v1/ai/status` | Bearer Supabase | Provider/model terkonfigurasi (tanpa key) |
| GET | `/v1/ai/models` | Bearer Supabase | Daftar model provider OpenAI-compatible (cache 60 detik) |
| POST | `/v1/ai/identify` | Bearer Supabase | Identifikasi foto (multipart `file`, `organ`, `provider`, `model`) |
| GET | `/admin` | token di browser | Halaman admin minimal |
| GET | `/v1/admin/stats` | `X-Admin-Token` | Statistik pemakaian in-memory |
| GET | `/v1/admin/config-status` | `X-Admin-Token` | Status konfigurasi (tanpa key) |

Respons identifikasi selalu berbentuk:

```json
{
  "provider": "plantnet",
  "model": null,
  "candidates": [
    {"name": "Tomat", "scientificName": "Solanum lycopersicum", "score": 0.92}
  ],
  "disclaimer": "Hasil Identifikasi AI — Harap verifikasi kembali."
}
```

`provider` pada request: `auto` (Pl@ntNet bila key-nya ada, selain itu
OpenAI-compatible), `plantnet`, atau `openai_compatible`.

## Mengisi key — di server Anda sendiri

> Jangan pernah menempel secret/API key ke chat. Isi langsung di file
> `.env` di mesin/server Anda, atau di secret manager platform deploy.

```bash
cd server
cp .env.example .env
# edit .env dengan editor Anda sendiri
```

Variabel penting (lihat `server/.env.example` untuk daftar lengkap):

| Variabel | Isi |
|----------|-----|
| `PLANTNET_API_KEY` | Key Pl@ntNet (opsional bila memakai provider lain) |
| `AI_BASE_URL` | Base URL OpenAI-compatible, mis. `https://api.openai.com/v1` |
| `AI_API_KEY` | Key provider tersebut |
| `AI_MODEL` | Model vision default, mis. `gpt-4o-mini` |
| `SUPABASE_URL` | URL project Supabase AGROPS (untuk JWKS) |
| `SUPABASE_JWT_SECRET` | Opsional; hanya bila project memakai HS256 lama |
| `ADMIN_TOKEN` | Token acak panjang untuk halaman/endpoint admin |
| `CORS_ORIGINS` | Origin web yang diizinkan (koma) |
| `RATE_LIMIT_PER_MINUTE` | Batas identifikasi per user/IP per menit |
| `MAX_UPLOAD_MB` | Batas ukuran foto |
| `ALLOW_ANONYMOUS_DEV` | `true` hanya untuk pengembangan lokal tanpa login |

File `.env` sudah masuk `.gitignore` server dan tidak ikut paket zip.

## Menjalankan lokal

```bash
cd server
python -m venv .venv
. .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Cek: buka `http://localhost:8000/health`.

Untuk HP fisik di jaringan yang sama, Base URL di aplikasi memakai IP
komputer server, mis. `http://192.168.1.10:8000`. Emulator Android
memakai `http://10.0.2.2:8000`.

## Deploy Docker

```bash
cd server
docker build -t agrops-ai-server .
docker run --env-file .env -p 8000:8000 agrops-ai-server
```

Di belakang reverse proxy produksi, pakai HTTPS. Token Supabase dan
foto tanaman tidak boleh lewat HTTP publik.

## Mengarahkan aplikasi ke server

1. Login di aplikasi dengan akun Supabase (token sesi dipakai server
   untuk mengenali staf).
2. Profil → Identifikasi AI → pilih **Server AGROPS (FastAPI)**.
3. Isi **Base URL server**, ketuk **Tes Koneksi**.
4. Pilih provider (Otomatis/Pl@ntNet/OpenAI-compatible) dan model
   bila tersedia, lalu Simpan.
5. Pindai seperti biasa. Jadwal otomatis sejak scan tetap terbentuk
   setelah tanaman hasil identifikasi disimpan.

Tanpa sesi login, server menolak dengan pesan jelas — kecuali server
sengaja dijalankan dengan `ALLOW_ANONYMOUS_DEV=true` untuk
pengembangan, yang dilabeli pada status server. Jangan aktifkan itu
di produksi: siapa pun yang tahu URL bisa memakai kuota AI Anda.

## Keamanan

- Key provider hanya di env server; tidak ada di aplikasi, respons
  API, maupun log yang dikembalikan ke klien.
- Token Supabase divalidasi (JWKS project, atau JWT secret HS256 bila
  dikonfigurasi); token kedaluwarsa/salah ditolak 401.
- Rate limit per user/IP, batas ukuran file, dan validasi tipe gambar
  (JPEG/PNG/WebP) sebelum diteruskan ke provider.
- Error upstream dipetakan ke pesan Bahasa Indonesia yang aman;
  header/body mentah provider tidak diteruskan.
- Endpoint admin memakai `ADMIN_TOKEN` terpisah dengan perbandingan
  konstan-waktu; token dimasukkan di browser admin dan hanya disimpan
  di `sessionStorage` browser itu.

## Keterbatasan yang jujur

- Statistik admin **in-memory**: reset setiap server restart, dan
  tidak akurat bila server dijalankan multi-worker/multi-instance.
  Untuk statistik permanen perlu database (belum dikerjakan).
- Rate limit juga in-memory per proses.
- Identifikasi OpenAI-compatible bergantung model vision yang dipilih;
  skor adalah estimasi model, bukan probabilitas terkalibrasi seperti
  Pl@ntNet. Disclaimer verifikasi tetap ditampilkan.
- Server harus online dan terjangkau HP; tidak ada antrean offline.
