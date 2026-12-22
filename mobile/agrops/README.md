# Agrops — Flutter

Smart Agriculture & Greenhouse Operations Management.
Material 3 · 390×844 · Plus Jakarta Sans · Bahasa Indonesia.

## Menjalankan

```bash
flutter pub get
flutter run                 # Android / iOS / web
flutter run -d chrome       # web
```

Masuk dengan akun demo yang sudah terisi (ketuk **Masuk**).

## Mode mockup & screenshot

Kode yang sama bisa me-render mockup untuk dokumentasi:

- `/?board=1` — 10 artboard (M01–M10) berdampingan, masing-masing 390×844.
- `/?screen=dashboard` — satu halaman penuh. Pilihan: `auth`, `dashboard`,
  `plants`, `detail`, `form`, `schedule`, `growth`, `ai`, `ai-result`,
  `profile`, `design`.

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

Catatan: data saat ini mock lokal (belum ada backend/API cuaca/model AI),
sesuai baseline spesifikasi Draft v1.0.

## Versi 2 (desain ulang dari pemetaan kebutuhan)

`lib/main_v2.dart` adalah desain v2 yang tidak terikat spec v1:
antrean rute Hari Ini, denah Blok, pindai sebagai aksi primer, catat cepat.
Jalankan dengan `flutter run -t lib/main_v2.dart`.
Pemetaan kebutuhannya ada di `docs/V2_NEEDS_MAP.md`.
