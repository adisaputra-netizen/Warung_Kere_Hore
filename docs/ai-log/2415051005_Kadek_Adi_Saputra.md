# AI-Log — Anggota 1 (Ketua): Kadek Adi Saputra (`2415051005`) — Warung Kere Hore

- **NIM / Nama:** `2415051005` — Kadek Adi Saputra
- **Username GitHub:** `@adisaputra-netizen`
- **Modul & Task:** `lib/core/`, `lib/features/auth_profile/` (`TASK-00`, `TASK-01`, `TASK-02`, `TASK-03`)

Dokumen ini mencatat riwayat otomatis setiap eksekusi perintah dan perubahan file oleh agen AI sesuai aturan **AI-Log** pada `AGENTS.md` bagian 7.

---

> *Riwayat di bawah ini (15 Desember 2026) dipindahkan utuh dari file log lama `docs/ai-logs/anggota-1.md`.*

## [2026-12-15 14:53:45 +08:00] - Task: SETUP (Persiapan Awal Proyek)
- **Ringkasan Prompt Asli:** Inisialisasi proyek Flutter `warung_kere_hore` di root repository tanpa membuat kode UI/fitur, menambahkan 7 dependencies utama (`supabase_flutter`, `provider`, `sqflite`, `path`, `image_picker`, `geolocator`, `intl`), membuat struktur folder kosong (`docs/ai-logs/`, `lib/core/`, dan 5 modul `lib/features/`), serta membuat file aturan wajib agen AI pada `AGENTS.md`.
- **Perintah Dijalankan:**
  - `flutter create . --project-name warung_kere_hore`
  - `flutter pub add supabase_flutter provider sqflite path image_picker geolocator intl`
- **File yang Diubah/Dibuat:**
  - Scaffolding awal Flutter (`pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `lib/main.dart`, `test/widget_test.dart`, serta direktori platform bawaan Flutter)
  - `AGENTS.md`
  - `docs/ai-logs/anggota-1.md`
  - `lib/core/config/.gitkeep`
  - `lib/core/constants/.gitkeep`
  - `lib/core/database/.gitkeep`
  - `lib/features/auth_profile/data/.gitkeep`
  - `lib/features/auth_profile/providers/.gitkeep`
  - `lib/features/auth_profile/screens/.gitkeep`
  - `lib/features/budget_tracker/data/.gitkeep`
  - `lib/features/budget_tracker/providers/.gitkeep`
  - `lib/features/budget_tracker/screens/.gitkeep`
  - `lib/features/warung_catalog/data/.gitkeep`
  - `lib/features/warung_catalog/providers/.gitkeep`
  - `lib/features/warung_catalog/screens/.gitkeep`
  - `lib/features/warung_submit/data/.gitkeep`
  - `lib/features/warung_submit/providers/.gitkeep`
  - `lib/features/warung_submit/screens/.gitkeep`
  - `lib/features/review_curator/data/.gitkeep`
  - `lib/features/review_curator/providers/.gitkeep`
  - `lib/features/review_curator/screens/.gitkeep`

## [2026-12-15 14:59:43 +08:00] - Task: SETUP (Penyusunan PRD)
- **Ringkasan Prompt Asli:** Menyepakati 3 aturan bisnis tim (`UNIQUE(warung_id, user_id)` untuk maksimal 1 ulasan per warung, warung baru berstatus `PENDING` dan disembunyikan dari katalog publik hingga `APPROVED` Kurator melalui RLS, serta kewajiban mengisi patokan alamat kos/gang manual meskipun GPS mati/ditolak) dan menyusun dokumen spesifikasi produk `docs/PRD.md` tanpa menulis kode aplikasi.
- **Perintah Dijalankan:** *(Tidak ada perintah terminal)*
- **File yang Diubah/Dibuat:**
  - `docs/PRD.md`
  - `docs/ai-logs/anggota-1.md`

## [2026-12-15 15:02:58 +08:00] - Task: SETUP (Penyusunan PRD, ARCHITECTURE, dan TASKS)
- **Ringkasan Prompt Asli:** Membuat dan melengkapi 3 dokumen perencanaan di folder `docs/` tanpa menulis kode UI/fitur: `docs/PRD.md` (masalah anak kos Singaraja, peran Mahasiswa & Kurator, Smart Budget Matcher, filter Halal/Non-Halal, skala rating 1-10, serta User Stories `US-01` s.d. `US-05` dan kriteria keberhasilan), `docs/ARCHITECTURE.md` (pola `Screen -> Provider -> Repository`, relasi Supabase `profiles`, `warungs`, `warung_menus`, `reviews` + RLS 2 peran, dan SQLite lokal `daily_budgets`, `daily_expenses`, `offline_warung_drafts`), serta `docs/TASKS.md` (pemetaan tepat 15 screen aktif `TASK-01` s.d. `TASK-15` untuk 5 anggota).
- **Perintah Dijalankan:** *(Tidak ada perintah terminal)*
- **File yang Diubah/Dibuat:**
  - `docs/PRD.md`
  - `docs/ARCHITECTURE.md`
  - `docs/TASKS.md`
  - `docs/ai-logs/anggota-1.md`

## [2026-12-15 15:12:15 +08:00] - Task: TASK-00 (Fondasi Core & Inisialisasi Main)
- **Ringkasan Prompt Asli:** Membuat file fondasi bersama di `lib/core/` (`env_config.dart` dengan `String.fromEnvironment` & `validate()`, `app_constants.dart` dengan konstanta kawasan kos Singaraja/kategori/jenis/porsi & `getRatingLabel(int score)`, serta `sqlite_helper.dart` dengan 3 tabel lokal `daily_budgets`, `daily_expenses`, dan `offline_warung_drafts`) dan memperbarui `lib/main.dart` (`WidgetsFlutterBinding`, `EnvConfig.validate()`, `Supabase.initialize`, dan root `MaterialApp` dengan `MultiProvider`) sebelum masuk ke screen fitur.
- **Perintah Dijalankan:** `flutter analyze`
- **File yang Diubah/Dibuat:**
  - `lib/core/config/env_config.dart`
  - `lib/core/constants/app_constants.dart`
  - `lib/core/database/sqlite_helper.dart`
  - `lib/main.dart`
  - `docs/ai-logs/anggota-1.md`

## [2026-12-15 15:13:33 +08:00] - Task: TASK-00 (Verifikasi Ulang Fondasi Core & Main)
- **Ringkasan Prompt Asli:** Pengiriman ulang instruksi pembuatan/pemeriksaan file fondasi `lib/core/config/env_config.dart`, `lib/core/constants/app_constants.dart`, `lib/core/database/sqlite_helper.dart`, serta pembaruan `lib/main.dart` sebelum masuk ke screen fitur.
- **Perintah Dijalankan:** *(Tidak ada perintah terminal — verifikasi pembacaan file bahwa keempat file fondasi telah lengkap dan sesuai spesifikasi)*
- **File yang Diubah/Dibuat:**
  - `docs/ai-logs/anggota-1.md` *(pencatatan verifikasi prompt)*

## [2026-12-15 18:05:51 +08:00] - Task: TASK-00 (Design System "Playful Street Food")
- **Ringkasan Prompt Asli:** Menerapkan Design System final `"Playful Street Food: Modern Affordable Culinary Finder"` (Slogan: `"Dompet Tipis, Perut Tetap Happy!"`) untuk keseragaman seluruh 15 screen tanpa membuat screen fitur: menambahkan `appSlogan` & `appThemeTitle` di `app_constants.dart`, membuat `AppTheme.lightTheme` berbasis font Poppins & palet warna resmi di `lib/core/theme/app_theme.dart`, memasang `AppTheme.lightTheme` pada `MaterialApp` di `lib/main.dart`, serta menambahkan aturan UI ketat di `AGENTS.md` (setelah `google_fonts` diinstal dan `dart analyze` dicek manual oleh pengguna).
- **Perintah Dijalankan:**
  - `flutter pub add google_fonts` *(dihentikan; diselesaikan secara manual oleh pengguna)*
  - `dart analyze` *(dihentikan; diverifikasi secara manual oleh pengguna)*
- **File yang Diubah/Dibuat:**
  - `lib/core/constants/app_constants.dart`
  - `lib/core/theme/app_theme.dart`
  - `lib/main.dart`
  - `AGENTS.md`
  - `docs/ai-logs/anggota-1.md`

---

## 2026-12-16 | SETUP - Migrasi AI-Log Pribadi Anggota 1
- **Prompt Asli:** "Baca dulu file AGENTS.md (terutama bagian 7 tentang aturan AI-Log). Saya adalah Anggota 1 (Ketua): Kadek Adi Saputra (NIM 2415051005, GitHub @adisaputra-netizen). Tolong lakukan hal berikut tanpa mengubah file kode maupun menjalankan git push: 1. Buat file AI-Log pribadi saya di `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` sesuai format pada `AGENTS.md`. 2. Pindahkan seluruh riwayat catatan setup tanggal 15 Desember 2026 dari `docs/ai-logs/anggota-1.md` ke dalam `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (jangan hilangkan riwayat lamanya). 3. Setelah berhasil dipindahkan, hapus file `docs/ai-logs/anggota-1.md` beserta folder lama `docs/ai-logs/`. 4. Jangan menyentuh atau menghapus file log milik anggota lain (misal `docs/ai-log/2415051036_Gede_Krisna_Adi_Pramana.md`). 5. Catat tindakan pemindahan ini sebagai entri terbaru di bagian bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` sesuai format `AGENTS.md`."
- **Tindakan Agen:**
  - Membuat file AI-Log pribadi `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` sesuai format `AGENTS.md` bagian 7.
  - Memindahkan utuh seluruh 6 entri riwayat setup tanggal 15 Desember 2026 dari `docs/ai-logs/anggota-1.md`.
  - Menghapus file lama `docs/ai-logs/anggota-1.md` beserta folder `docs/ai-logs/` tanpa menyentuh file kode maupun log anggota lain.
  - File dibuat/dihapus: dibuat `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus `docs/ai-logs/anggota-1.md` dan `docs/ai-logs/`.
- **Verifikasi Mahasiswa:** Sudah dicek langsung di Dashboard Supabase (Table Editor, SQL Editor, Authentication, dan Storage) serta koneksi dari aplikasi Flutter melalui `--dart-define`. Struktur tabel utama (`profiles`, `warungs`, `warung_menus`, `reviews`), data awal, aturan RLS, bucket storage, dan `check constraint` kolom `role` (`'ngekos'`, `'kurator'`) sudah dipahami. Izin akses `GRANT` pada tabel juga sudah diterapkan untuk mengatasi error `42501` sehingga pembacaan profil di Chrome berjalan normal.

## 2026-12-16 | TASK-01 - Auth Repository, Provider & Login Screen
- **Prompt Asli:**
  ```text
  Kerjakan HANYA `TASK-01` dari `docs/TASKS.md` di folder `lib/features/auth_profile/` dengan pola Screen - Provider - Repository dan ikuti tema Playful Street Food (`AppTheme`: background krem `AppTheme.backgroundColor`, card putih radius 16, tombol utama oranye `AppTheme.primaryColor`, font Poppins). Fokus menulis kode tanpa menjalankan perintah terminal yang lama/blocking:

  1. Buat `lib/features/auth_profile/data/auth_repository.dart` yang menangani:
     - `signIn(String email, String password)`
     - `signUp({required String email, required String password, required String nim, required String fullName, required String kosArea, required String role})` (kirim `nim`, `full_name`, `kos_area`, dan `role` ke parameter `data` pada `supabase.auth.signUp`, serta lakukan `upsert` ke tabel `public.profiles` bila `user != null` sebagai pengaman agar baris profil pasti tersimpan)
     - `getCurrentProfile()` (mengambil baris profil user login dari tabel `public.profiles`)
     - `signOut()`
  2. Buat `lib/features/auth_profile/providers/auth_provider.dart` (`ChangeNotifier`) untuk mengelola state `isLoading`, `errorMessage`, dan `currentProfile` (termasuk getter `isKurator` dan `kosArea`).
  3. Buat `lib/features/auth_profile/screens/login_screen.dart` (Screen 1) yang menampilkan judul "Warung Kere Hore", slogan "Dompet Tipis, Perut Tetap Happy!", form email & password (validasi email valid & password min 6 karakter), indikator loading, pesan error, dan tombol navigasi ke `RegisterScreen`.
  4. Daftarkan `AuthProvider` di `MultiProvider` pada `lib/main.dart` dan jadikan `LoginScreen` sebagai halaman awal jika sesi user belum aktif.

  WAJIB catat seluruh proses dan perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-16 | TASK-01 - Auth Repository, Provider & Login Screen`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Membuat kontrak `AuthRepository` (`SupabaseAuthRepository`) dan model `UserProfile` untuk `signIn`, `signUp` (mengirim `nim`, `full_name`, `kos_area`, `role` ke metadata `signUp` + pengaman `upsert` ke `public.profiles`), `getCurrentProfile`, dan `signOut`.
  - Membuat `AuthProvider` (`ChangeNotifier`) untuk mengelola `isLoading`, `errorMessage`, `currentProfile`, serta getter `isKurator`, `kosArea`, dan status sesi aktif.
  - Membuat `LoginScreen` (Screen 1) dengan tema Playful Street Food (`AppTheme`), validasi email & password (min. 6 karakter), state loading, banner sesi kosong, pesan error ramah pengguna, dan tombol navigasi ke `RegisterScreen`, lalu mendaftarkan `AuthProvider` serta menjadikan `LoginScreen` halaman awal sesi belum aktif di `lib/main.dart`.
  - File dibuat/diubah/dihapus: dibuat `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/screens/login_screen.dart`; diubah `lib/main.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Sudah dicek di Chrome dan dijalankan `flutter analyze` tanpa error. Alur pemisahan layar (`login_screen.dart`), state (`auth_provider.dart`), dan query Supabase (`auth_repository.dart`) sudah dipahami. Pesan error autentikasi seperti email sudah terdaftar maupun sesi login sudah tampil sesuai alur.


