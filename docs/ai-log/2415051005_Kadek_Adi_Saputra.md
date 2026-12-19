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

## 2026-12-16 | TASK-02 - Register Screen (Lokasi Kos & Peran)
- **Prompt Asli:**
  ```text
  Kerjakan HANYA `TASK-02` dari `docs/TASKS.md` di folder `lib/features/auth_profile/` dengan mengikuti tema Playful Street Food (`AppTheme`: background krem `AppTheme.backgroundColor`, card putih radius 16, tombol utama oranye `AppTheme.primaryColor`, font Poppins) dan aturan `AGENTS.md`. Fokus menulis kode tanpa menjalankan perintah terminal yang lama/blocking:

  1. Buat `lib/features/auth_profile/screens/register_screen.dart` (Screen 2) yang terhubung ke `AuthProvider`.
  2. Sediakan input wajib:
     - Nama Lengkap
     - NIM
     - Email
     - Password (minimal 6 karakter)
     - Konfirmasi Password (validasi wajib sama persis dengan Password)
     - Dropdown Lokasi Tempat Tinggal/Kos dari `AppConstants.kosAreas` (`Banyuning`, `Penarukan`, `Kampung Baru`, `Jinengdalem`, `Lainnya`)
     - Pilihan Peran (`mahasiswa` atau `kurator`) beserta keterangan singkat perbedaan fungsi kedua peran tersebut
  3. Pastikan tombol navigasi ke `RegisterScreen` di `lib/features/auth_profile/screens/login_screen.dart` sudah terhubung dengan benar.
  4. Tangani validasi form, state loading pada tombol daftar, tampilan pesan error yang ramah pengguna, serta notifikasi/navigasi setelah registrasi berhasil.

  WAJIB catat seluruh proses dan perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-16 | TASK-02 - Register Screen (Lokasi Kos & Peran)`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Membuat `RegisterScreen` (Screen 2) sesuai Design System Playful Street Food (`AppTheme`) yang terhubung ke `AuthProvider` tanpa akses langsung ke Supabase/SQLite, dilengkapi input wajib Nama Lengkap, NIM, Email, Password (min. 6 karakter), Konfirmasi Password (wajib sama persis), Dropdown Lokasi Kos dari `AppConstants.kosAreas`, serta pilihan peran (`mahasiswa` atau `kurator`) beserta penjelasan perbedaan fungsinya.
  - Menangani validasi seluruh field form, empty/initial state pilihan kawasan kos, indikator loading pada tombol daftar, banner & `SnackBar` pesan error ramah pengguna, serta notifikasi dan navigasi otomatis setelah registrasi berhasil.
  - Menghubungkan tombol navigasi `RegisterScreen` pada `LoginScreen` serta mendaftarkan route `'/register'` di `lib/main.dart`, sekaligus menyelaraskan penyimpanan nilai peran (`mahasiswa`/`kurator`) di `AuthProvider` dan `AuthRepository`.
  - File dibuat/diubah/dihapus: dibuat `lib/features/auth_profile/screens/register_screen.dart`; diubah `lib/features/auth_profile/screens/login_screen.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/data/auth_repository.dart`, `lib/main.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Sudah diuji di Chrome dan lolos `flutter analyze`. Kolom input NIM sudah dihapus dari form pendaftaran, pilihan peran sudah berubah menjadi `ngekos` dan `kurator`, serta dropdown lokasi kos tampil sesuai PRD terbaru. Alur parameter opsional `nim = '-'` pada `signUp` sudah dipahami.

## 2026-12-16 | REVISI-PRD-AUTH - Ubah Peran ke Ngekos & Hapus Input NIM
- **Prompt Asli:**
  ```text
  Lakukan revisi pada dokumen `docs/PRD.md` dan modul `lib/features/auth_profile/` untuk mengubah sasaran pengguna dari khusus mahasiswa ber-NIM menjadi semua anak kos/perantau (`ngekos`) di Singaraja. Ikuti tema Playful Street Food (`AppTheme`) dan jangan menjalankan perintah terminal yang lama/blocking:

  1. Revisi `docs/PRD.md`:
     - Ubah sasaran pengguna pada Bagian 1, Bagian 2 (`2.1`), Bagian 3, dan Bagian 4 (`US-01` s.d. `US-05`) dari khusus "Mahasiswa" menjadi "Anak Kos / Penghuni Kos (`ngekos`)" di Singaraja, serta hapus syarat input `NIM` pada pendaftaran akun pengguna.
     - Pertahankan peran kedua yaitu `KURATOR` (`kurator`) sebagai verifikator warung, dan tetap cantumkan informasi **About Tim Pengembang (5 Nama, 5 NIM Mahasiswa Undiksha, dan pembagian 3 screen)** pada `US-01`.
  2. Revisi `lib/features/auth_profile/screens/register_screen.dart` (Screen 2):
     - Hapus field input `NIM` sepenuhnya dari form pendaftaran.
     - Ubah opsi pilihan peran pertama dari `Mahasiswa (mahasiswa)` menjadi `Anak Kos / Ngekos (ngekos)` dengan deskripsi: *"Mencari warung murah terverifikasi, menghitung batas makan harian (Smart Budget), mengajukan temuan warung baru, serta menulis review skor 1–10 & ukuran porsi."*
     - Pertahankan opsi peran kedua `Kurator (kurator)` dan dropdown Lokasi Tempat Tinggal / Kos (`AppConstants.kosAreas`).
  3. Sesuaikan `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, dan `lib/features/auth_profile/screens/profile_about_screen.dart`:
     - Jadikan parameter `nim` bersifat opsional / default `'-'` saat `signUp` sehingga tidak wajib diisi user saat registrasi.
     - Pada `ProfileAboutScreen`, tampilkan badge peran `Anak Kos (Ngekos)` untuk role `'ngekos'` dan `Kurator` untuk role `'kurator'`, sembunyikan baris NIM di card profil user jika nilainya `'-'` atau kosong, namun **tetap tampilkan 5 NIM anggota kelompok** pada card "Tentang Aplikasi (About)".

  WAJIB catat seluruh proses dan perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-16 | REVISI-PRD-AUTH - Ubah Peran ke Ngekos & Hapus Input NIM`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Merevisi `docs/PRD.md` (Bagian 1, Bagian 2.1, Bagian 3, dan Bagian 4 `US-01` s.d. `US-05`) untuk mengubah sasaran pengguna menjadi semua Anak Kos / Penghuni Kos (`ngekos`) di Singaraja tanpa syarat input NIM pengguna, sambil tetap mempertahankan peran `KURATOR` (`kurator`) dan informasi About 5 NIM Tim Pengembang pada `US-01`.
  - Menghapus input NIM sepenuhnya dari `RegisterScreen`, mengubah opsi peran pertama menjadi `Anak Kos / Ngekos (ngekos)` beserta deskripsinya, mempertahankan `Kurator (kurator)` & dropdown `AppConstants.kosAreas`, serta menyelaraskan teks sesi di `LoginScreen` dan `AppConstants`.
  - Menjadikan parameter `nim` opsional (`default '-'`) pada `signUp` di `AuthRepository` & `AuthProvider`, menambahkan getter `roleDisplayLabel` (`Anak Kos (Ngekos)` / `Kurator`) dan `hasDisplayableNim` (menyembunyikan NIM jika `'-'` atau kosong) di `UserProfile` & kartu sesi `lib/main.dart` *(catatan: `profile_about_screen.dart` / `TASK-03` belum ada di repository sehingga belum dibuat agar tetap mematuhi aturan 1 task per prompt pada `AGENTS.md`)*.
  - File dibuat/diubah/dihapus: dibuat *(tidak ada)*; diubah `docs/PRD.md`, `lib/core/constants/app_constants.dart`, `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/screens/register_screen.dart`, `lib/features/auth_profile/screens/login_screen.dart`, `lib/main.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Isi perubahan pada `docs/PRD.md` sudah dibaca ulang dan dipahami: target pengguna diperluas menjadi penghuni kos/perantau (`ngekos`) di Singaraja, syarat input `NIM` pada alur registrasi (`US-01`) dihapus, peran `kurator` tetap dipertahankan sebagai verifikator, dan daftar 5 nama serta 5 NIM tim tetap ditampilkan di halaman About. Revisi ini sudah di-merge ke `main` melalui PR #4 (`docs/revisi-prd-ngekos`, commit `6397f35`). Implementasi sisi auth dan aturan `role` pada tabel `profiles` Supabase juga sudah diselaraskan dengan PRD terbaru serta dicek via `flutter analyze` tanpa error.

## 2026-12-16 | REVISI-TASK-02 - Hapus Input NIM & Ubah Peran ke Ngekos
- **Prompt Asli:**
  ```text
   Revisi kode `TASK-02` pada modul `lib/features/auth_profile/` agar 100% selaras dengan `docs/PRD.md` terbaru (peran `ngekos` & `kurator`, tanpa input NIM saat pendaftaran). Ikuti tema Playful Street Food (`AppTheme`) dan jangan menjalankan perintah terminal yang lama/blocking:

  1. Perbarui `lib/features/auth_profile/data/auth_repository.dart` dan `lib/features/auth_profile/providers/auth_provider.dart`:
     - Ubah parameter `nim` pada method `signUp` menjadi opsional dengan nilai default `'-'` (`String nim = '-'`) sehingga user tidak perlu mengisi NIM saat registrasi.
     - Pastikan default peran pengguna baru adalah `'ngekos'`.
  2. Perbarui `lib/features/auth_profile/screens/register_screen.dart` (Screen 2):
     - Hapus field input `NIM` sepenuhnya dari form pendaftaran.
     - Ubah opsi pilihan peran pertama dari `Mahasiswa (mahasiswa)` menjadi `Anak Kos / Ngekos (ngekos)` dengan deskripsi: "Mencari warung murah terverifikasi, menghitung batas makan harian (Smart Budget), mengajukan temuan warung baru, serta menulis review skor 1–10 & ukuran porsi."
     - Pertahankan opsi peran kedua `Kurator (kurator)` serta dropdown Lokasi Tempat Tinggal / Kos (`AppConstants.kosAreas`).

  WAJIB catat seluruh proses dan perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-16 | REVISI-TASK-02 - Hapus Input NIM & Ubah Peran ke Ngekos`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Memperbarui `AuthRepository` (`SupabaseAuthRepository`), model `UserProfile`, dan `AuthProvider` agar parameter `nim` pada `signUp` bersifat opsional (`String nim = '-'`) dan default peran pengguna baru terkunci ke `'ngekos'` (`String role = 'ngekos'`).
  - Memastikan `RegisterScreen` (Screen 2) tidak lagi memuat field input `NIM`, menggunakan opsi peran pertama `Anak Kos / Ngekos (ngekos)` dengan deskripsi sesuai spesifikasi, serta mempertahankan opsi `Kurator (kurator)` dan dropdown lokasi kos `AppConstants.kosAreas`.
  - File dibuat/diubah/dihapus: dibuat *(tidak ada)*; diubah `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/screens/register_screen.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Sudah diuji di Chrome dan lolos `flutter analyze`. Kolom input NIM sudah dihapus dari form pendaftaran, pilihan peran sudah berubah menjadi `ngekos` dan `kurator`, serta dropdown lokasi kos tampil sesuai PRD terbaru. Alur parameter opsional `nim = '-'` pada `signUp` sudah dipahami.

## 2026-12-16 | TASK-03 - Profile & About 5 NIM Screen
- **Prompt Asli:**
  ```text
  Kerjakan HANYA `TASK-03` dari `docs/TASKS.md` di folder `lib/features/auth_profile/` dengan pola Screen - Provider - Repository dan tema Playful Street Food (`AppTheme`: background krem `AppTheme.backgroundColor`, card putih radius 16, tombol utama oranye `AppTheme.primaryColor`, aksen merah `AppTheme.secondaryColor`, aksen hijau `AppTheme.accentColor`, font Poppins). Fokus menulis kode tanpa menjalankan perintah terminal yang lama/blocking:

  1. Buat `lib/features/auth_profile/screens/profile_about_screen.dart` (Screen 3) yang terhubung ke `AuthProvider` (DILARANG memanggil Supabase langsung di file screen):
     - Tampilkan card Profil Pengguna aktif berisi **Nama Lengkap**, **Email**, **Lokasi Kos**, serta **Badge Peran** (`Kurator` berwarna oranye/aksen untuk role `'kurator'` atau `Anak Kos (Ngekos)` berwarna hijau `AppTheme.accentColor` untuk role `'ngekos'`). Sembunyikan baris NIM pada card profil pengguna jika nilainya `'-'` atau kosong.
     - Tambahkan card **"Tentang Aplikasi (About)"** yang menampilkan nama tema **"Playful Street Food: Modern Affordable Culinary Finder"**, slogan **"Dompet Tipis, Perut Tetap Happy!"**, serta daftar lengkap **5 anggota tim pengembang** (ambil Nama lengkap, 5 NIM Mahasiswa Undiksha, dan pembagian 3 screen masing-masing secara akurat dari `docs/TASKS.md` dan file log di folder `docs/ai-log/`).
     - Tambahkan tombol **Logout** berwarna merah (`AppTheme.secondaryColor`) dengan konfirmasi dialog singkat yang memanggil `authProvider.signOut()` lalu mengarahkan pengguna kembali ke `LoginScreen` (`pushAndRemoveUntil`).
  2. Perbarui navigasi & routing:
     - Pastikan setelah **Login** (`login_screen.dart`) maupun **Register** (`register_screen.dart`) berhasil, pengguna langsung diarahkan ke `ProfileAboutScreen` (`pushAndRemoveUntil`).
     - Perbarui `lib/main.dart` agar saat aplikasi pertama kali dibuka, jika sesi Supabase sudah aktif (`currentSession != null`), profil dimuat melalui `AuthProvider` dan halaman awal langsung diarahkan ke `ProfileAboutScreen` (sementara untuk pengujian modul Anggota 1).

  WAJIB catat seluruh proses dan perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-16 | TASK-03 - Profile & About 5 NIM Screen`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Membuat `ProfileAboutScreen` (Screen 3) sesuai pola `Screen -> Provider -> Repository` dan tema Playful Street Food (`AppTheme`), mencakup card Profil Pengguna aktif (Nama Lengkap, Email, Lokasi Kos, Badge Peran `Kurator` oranye / `Anak Kos (Ngekos)` hijau, penyembunyian baris NIM bila `'-'`/kosong, fitur edit Nama & Lokasi Kos, serta penanganan loading/empty/error state).
  - Menambahkan card **"Tentang Aplikasi (About)"** berisi tema `"Playful Street Food: Modern Affordable Culinary Finder"`, slogan `"Dompet Tipis, Perut Tetap Happy!"`, daftar akurat 5 Nama & 5 NIM Mahasiswa Undiksha beserta pembagian 3 screen masing-masing, serta tombol **Logout** merah (`AppTheme.secondaryColor`) berkonfirmasi dialog yang memanggil `authProvider.signOut()` dan `pushAndRemoveUntil` ke `LoginScreen`.
  - Menambahkan `updateProfile` pada `AuthRepository` & `AuthProvider`, serta memperbarui `login_screen.dart`, `register_screen.dart`, dan `lib/main.dart` agar login, registrasi, maupun sesi awal yang sudah aktif (`currentSession != null`) langsung mengarahkan pengguna ke `ProfileAboutScreen`.
  - File dibuat/diubah/dihapus: dibuat `lib/features/auth_profile/screens/profile_about_screen.dart`; diubah `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/screens/login_screen.dart`, `lib/features/auth_profile/screens/register_screen.dart`, `lib/main.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Sudah dijalankan di Chrome dan `flutter analyze` bersih. Card profil, penyembunyian baris NIM saat kosong/`-`, daftar 5 NIM anggota tim pada kartu About, serta tombol Logout kembali ke `LoginScreen` sudah dicek. (Catatan kendala saat uji: sempat muncul error `42501` izin tabel `profiles` dan sudah ditangani melalui `GRANT` di SQL Editor Supabase; alur `ProfileAboutScreen` dan routing di `main.dart` sudah dipahami.)

## 2026-12-17 | REFACTOR-ROLE - Penyeragaman Konstanta roleKurator ke Huruf Kecil
- **Prompt Asli:**
  ```text
  Rapikan dan seragamkan konstanta peran kurator menjadi huruf kecil (`'kurator'`) agar konsisten dengan `roleNgekos = 'ngekos'` dan check constraint tabel `profiles` di Supabase. Fokus hanya mengedit kode berikut, JANGAN menjalankan perintah terminal yang lama/blocking, dan JANGAN menjalankan `git commit` atau `git push`:

  1. `lib/core/constants/app_constants.dart`:
     - Ubah `static const String roleKurator = 'KURATOR';` (sekitar baris 52) menjadi `static const String roleKurator = 'kurator';`.
     - Ubah `userRoles` menjadi `static const List<String> userRoles = <String>[roleNgekos, roleKurator];`.
     - Biarkan `roleMahasiswa` tidak diubah dulu agar diff tetap minimal.
  2. `lib/features/auth_profile/data/auth_repository.dart`:
     - Pada sekitar baris 27, ubah `role.trim().toUpperCase() == AppConstants.roleKurator;` menjadi `role.trim().toLowerCase() == AppConstants.roleKurator;`.
  3. `lib/features/auth_profile/providers/auth_provider.dart`:
     - Pada sekitar baris 52, ubah `(_currentProfile?.role.trim().toUpperCase() == AppConstants.roleKurator);` menjadi `(_currentProfile?.role.trim().toLowerCase() == AppConstants.roleKurator);`.
  4. `lib/features/auth_profile/screens/register_screen.dart`:
     - Hapus konstanta lokal `static const String _roleKurator = 'kurator';` (sekitar baris 23) dan ganti pemakaian `roleValue: _roleKurator,` (sekitar baris 453) menjadi `roleValue: AppConstants.roleKurator,`. Pastikan import `AppConstants` sudah tersedia.
  5. Cek singkat seluruh file lain di folder `lib/features/auth_profile/`—jika masih ada perbandingan role memakai `.toUpperCase()` atau literal `'KURATOR'`, sesuaikan menjadi `.toLowerCase()` atau `AppConstants.roleKurator`.

  WAJIB catat perubahan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` (DILARANG membuat folder `docs/ai-logs/` lagi) dengan format:
  - Header `## 2026-12-17 | REFACTOR-ROLE - Penyeragaman Konstanta roleKurator ke Huruf Kecil`
  - **Prompt Asli:** (salin seluruh prompt ini secara verbatim/utuh)
  - **Tindakan Agen:** (ringkasan perubahan & daftar `File dibuat/diubah/dihapus:`)
  - **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
  ```
- **Tindakan Agen:**
  - Mengubah `AppConstants.roleKurator` menjadi `'kurator'` dan `AppConstants.userRoles` menjadi `[roleNgekos, roleKurator]` di `lib/core/constants/app_constants.dart` (tanpa mengubah `roleMahasiswa`).
  - Memperbarui perbandingan `isKurator` menjadi `.toLowerCase() == AppConstants.roleKurator` di `auth_repository.dart` dan `auth_provider.dart`, serta merapikan normalisasi role ke lowercase pada `signUp`.
  - Menghapus konstanta lokal `_roleKurator` di `register_screen.dart` dan menggantinya dengan `AppConstants.roleKurator`, serta memverifikasi seluruh file di `lib/features/auth_profile/` bebas dari `.toUpperCase()` atau literal `'KURATOR'`.
  - File dibuat/diubah/dihapus: dibuat *(tidak ada)*; diubah `lib/core/constants/app_constants.dart`, `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/providers/auth_provider.dart`, `lib/features/auth_profile/screens/register_screen.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** Sudah dicek dengan `flutter analyze` dengan hasil `No issues found`. Memahami perubahan penyeragaman `AppConstants.roleKurator` menjadi huruf kecil `'kurator'` agar konsisten dengan `AppConstants.roleNgekos = 'ngekos'` dan aturan `check constraint` tabel `profiles` di Supabase, penggantian `.toUpperCase()` ke `.toLowerCase()` pada `auth_repository.dart` dan `auth_provider.dart`, serta penggantian `_roleKurator` menjadi `AppConstants.roleKurator` pada `register_screen.dart`.

## 2026-12-19 | TASK-16 - Integrasi MainNavigationShell & Routing Lintas Modul
- **Prompt Asli:**
  ```text
  Semua modul Anggota 1 s.d. Anggota 5 sudah di-merge ke main, tetapi setelah login aplikasi masih langsung masuk ke `ProfileAboutScreen` tanpa navigasi ke modul lain.

  Tolong:
  1. Periksa seluruh file screen yang tersedia di dalam `lib/features/` (auth_profile, budget, catalog, warung_submit, review_curator atau nama folder serupa).
  2. Buat atau perbarui halaman navigasi utama (misalnya `MainNavigationShell` dengan `BottomNavigationBar`) yang menyambungkan modul-modul tersebut menjadi tab utama yang rapi (minimal: Katalog/Beranda, Budget, Tambah Warung, Review/Kurator jika role kurator, dan Profil).
  3. Hubungkan `lib/main.dart` agar setelah pengguna login berhasil, aplikasi langsung mengarah ke `MainNavigationShell` tersebut (bukan hanya `ProfileAboutScreen`).
  4. Pastikan pengecekan role kurator tetap menggunakan `AppConstants.roleKurator` (`'kurator'`) atau getter `isKurator` dari `AuthProvider`.
  5. Jangan ubah logika internal fitur milik anggota lain kecuali jika ada import/parameter yang wajib disesuaikan.
  6. JANGAN menjalankan `git commit` atau `git push`.

  Catat tindakan ini di bagian paling bawah `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`.
  ```
- **Tindakan Agen:**
  - Memeriksa seluruh 15 screen aktif & provider pada 5 modul (`auth_profile`, `budget_tracker`, `warung_catalog`, `warung_submit`, `review_curator`) dan membuat `MainNavigationShell` berbasis `BottomNavigationBar` (`IndexedStack`) dengan tab **Beranda**, **Budget**, **Tambah**, **Kurator** (hanya muncul bila `AuthProvider.isKurator` atau `role == AppConstants.roleKurator`), dan **Profil**, mengikuti Design System `AppTheme`.
  - Mendaftarkan seluruh `Repository` & `Provider` kelima modul di `MultiProvider` serta seluruh named routes / `onGenerateRoute` (`/home`, `/login`, `/register`, `/profile`, `/budget-calculator`, `/add-expense`, `/budget-history`, `/warung-home`, `/warung-filter`, `/warung-detail`, `/warung-form`, `/location-picker`, `/warung-drafts`, `/write-review`, `/warung-reviews`, `/curator-moderation`) pada `lib/main.dart`.
  - Mengubah tujuan navigasi pasca-login, pasca-register, dan sesi aktif di `_AuthGate` (`lib/main.dart`), `login_screen.dart`, serta `register_screen.dart` menjadi `MainNavigationShell`, tanpa mengubah logika internal modul anggota lain.
  - File dibuat/diubah/dihapus: dibuat `lib/core/navigation/main_navigation_shell.dart`; diubah `lib/main.dart`, `lib/features/auth_profile/screens/login_screen.dart`, `lib/features/auth_profile/screens/register_screen.dart`, `docs/ai-log/2415051005_Kadek_Adi_Saputra.md`; dihapus *(tidak ada)*.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
