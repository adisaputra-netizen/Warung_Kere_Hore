# Warung Kere Hore (`warung_kere_hore`)

Aplikasi mobile Flutter untuk membantu mahasiswa kos di Singaraja (Universitas Pendidikan Ganesha) merencanakan saldo makan harian (*Smart Budget Matcher* offline), mencari warung murah terverifikasi dengan filter ketat **Halal / Non-Halal**, mengajukan warung baru berbasis kamera/GPS/patokan kos (termasuk mode draft offline), serta memberi ulasan jujur berskala **1–10** dan ukuran porsi dengan moderasi **Kurator (Supabase RLS)**.

Proyek ini dikerjakan sebagai **Proyek UAS Pengembangan Aplikasi Mobile — Teknik Informatika Undiksha** (Tim 5 Anggota, 15 Screen Aktif, Alur *Vibe Coding* Terstruktur Worksheet 11b).

---

## Fitur Utama
- **Autentikasi & 2 Peran RLS (`MAHASISWA` & `KURATOR`):** Supabase Auth + profil lokasi kos + halaman About 5 NIM.
- **Smart Budget Matcher & Pencatat Pengeluaran Offline (SQLite):** Hitung batas harga per porsi secara dinamis dari sisa saldo harian dan rekap pengeluaran tanpa bergantung pada internet.
- **Katalog Warung Terverifikasi & Filter Ketat Berlapis:** Hanya menampilkan warung `APPROVED`, dilengkapi filter Halal/Non-Halal, rentang harga, 4 kategori menu, dan 5 jenis bahan utama.
- **Pengajuan Warung, Kamera, GPS Fallback, & Draft Offline:** Kompresi & unggah foto ke Supabase Storage (`warung-photos`), penguncian otomatis `Babi -> NON_HALAL`, fallback patokan alamat kos bila GPS mati/ditolak, dan sinkronisasi draft SQLite.
- **Ulasan Skor 1–10, Ukuran Porsi, & Moderasi Kurator:** Label rasa otomatis (`Enak` s.d. `Busuk`), anti-spam `UNIQUE(warung_id, user_id)`, dan dashboard moderasi khusus `KURATOR` berbasis Supabase RLS.

---

## Tim Pengembang (5 Anggota — 15 Screen Aktif)

| Anggota | Nama & NIM | GitHub | Modul Fitur | Screen |
| :---: | :--- | :--- | :--- | :--- |
| **1 (Ketua)** | Kadek Adi Saputra (`2415051005`) | `@adisaputra-netizen` | `lib/features/auth_profile/` | Screen 1–3 (Login, Register, Profil & About) |
| **2** | I Ketut Darmawan Wirakusuma (`2415051021`) | `@Darmaxfubuki` | `lib/features/budget_tracker/` | Screen 4–6 (Smart Budget, Catat Pengeluaran, Rekap) |
| **3** | Gede Krisna Adi Pramana (`2415051036`) | `@gedek0815-maker` | `lib/features/warung_catalog/` | Screen 7–9 (Beranda, Filter Berlapis, Detail Warung) |
| **4** | Made Dwi Sulaksana (`2415051047`) | `@dwisulaksana-cmyk` | `lib/features/warung_submit/` | Screen 10–12 (Form & Kamera, GPS/Patokan, Draft Offline) |
| **5** | Made Darma Krisaryawan (`2415051081`) | `@darmakrisaryawan-sys` | `lib/features/review_curator/` | Screen 13–15 (Tulis Review, Daftar Ulasan, Moderasi Kurator) |

---

## Struktur Dokumen AIDLC (Worksheet 11b)
- `AGENTS.md` — Kontrak wajib agen AI (`Screen -> Provider -> Repository`, anti-hardcode, isolasi folder, aturan `ai-log`).
- `docs/input/ide.md` — Diskusi masalah awal, klarifikasi, dan batasan ruang lingkup.
- `docs/PRD.md` — Spesifikasi produk, aturan bisnis, *User Stories* (`US-01` s.d. `US-05`), dan kriteria keberhasilan.
- `docs/ARCHITECTURE.md` — Arsitektur teknis, kontrak model & route bersama, ERD Supabase + RLS + Storage, dan SQLite lokal.
- `docs/TASKS.md` — Pembagian 15 screen aktif, kriteria uji positif/negatif, dan fase integrasi/rilis.
- `docs/ai-log/` — Catatan prompt & verifikasi mahasiswa per anggota (`<NIM_atau_Nama>.md`).

---

## Cara Menjalankan & Build APK (`--dart-define`)

Kredensial Supabase **tidak pernah di-hardcode** di dalam kode sumber. Jalankan aplikasi dengan menyertakan `SUPABASE_URL` dan `SUPABASE_ANON_KEY`:

> **Catatan API Key Supabase:** Pada dashboard Supabase terbaru, gunakan **Publishable Key** (`sb_publishable_...`) di menu **Project Settings → API Keys** sebagai nilai `--dart-define=SUPABASE_ANON_KEY=...` (diteruskan ke parameter `publishableKey` pada `Supabase.initialize`).

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
```

### Pengujian & Build Rilis APK
```bash
flutter analyze
flutter test
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
```
