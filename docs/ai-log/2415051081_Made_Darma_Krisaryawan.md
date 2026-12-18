## 2026-12-18 | TASK-13 - Form Tulis Review Anak Kos (Skor 1-10 & Ukuran Porsi)
- **Prompt Asli:** "Kerjakan HANYA TASK-13 (Screen 13: Form Tulis Review Anak Kos - Skor 1-10 & Ukuran Porsi) untuk Anggota 5 sesuai AGENTS.md, docs/ARCHITECTURE.md, dan docs/TASKS.md. Jangan mengerjakan TASK-14 atau TASK-15.

Ketentuan wajib yang harus dipatuhi:
1. Isolasi folder: Hanya buat atau ubah file di dalam `lib/features/review_curator/`. Jangan menyentuh folder `lib/features/` milik anggota lain.
2. Arsitektur berlapis (`Screen -> Provider -> Abstract Repository`):
   - `lib/features/review_curator/data/review_curator_repository.dart`: Buat `abstract interface class ReviewCuratorRepository` dan implementasi `SupabaseReviewCuratorRepository` untuk mengambil ulasan user pada warung tertentu, insert ulasan baru, dan update ulasan milik sendiri.
   - `lib/features/review_curator/providers/review_curator_provider.dart`: Buat `ReviewCuratorProvider` (`ChangeNotifier`) yang menerima `ReviewCuratorRepository` lewat constructor (dependency injection) agar mendukung fake repository saat test.
   - `lib/features/review_curator/screens/write_review_screen.dart`: DILARANG mengimpor atau memanggil `Supabase.instance.client` / `sqflite` secara langsung di file screen.
3. Fungsionalitas TASK-13:
   - Menerima argumen route `warungId` (`String`) dan `warungName` (`String`).
   - Pemilih Skor 1–10 yang langsung menampilkan label rasa otomatis sesuai constraint DB: `9–10 Enak`, `6–8 Lumayan`, `3–5 Kurang Enak`, `1–2 Busuk`.
   - Pemilih Ukuran Porsi: `Porsi Kuli/Banyak`, `Pas`, `Sedikit`.
   - Input komentar (validasi tidak boleh kosong atau hanya spasi).
   - Aturan anti-spam `UNIQUE(warung_id, user_id)`: Cek saat halaman dimuat apakah user sudah pernah mengulas warung tersebut. Jika sudah, otomatis masuk mode \"Perbarui Ulasan\". Tangani juga error duplikasi dari database dengan pesan ramah pengguna.
4. Standar 4 state wajib di Screen: Validasi Input, State Loading (indikator loading/disable tombol saat kirim), Empty/Initial State, dan Pesan Error ramah pengguna (SnackBar/banner + tombol Coba Lagi).
5. Design System wajib (`AppTheme`): Gunakan background `AppTheme.backgroundColor` (#FFF4DF), tombol aksi utama `AppTheme.primaryColor` (#F5A623) dengan `AppTheme.defaultRadius` (16), Card putih (`AppTheme.cardColor`), font Poppins warna `AppTheme.textPrimaryColor` (#332B24), dan ikon rounded/outlined. Dilarang hardcode warna acak di screen.
6. Keamanan & AI-Log: Dilarang hardcode API key/URL Supabase. Setelah selesai, WAJIB otomatis append catatan baru ke `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md` sesuai format AGENTS.md (Tanggal & ID Task, Prompt Asli persis, Tindakan Agen maks. 4 baris, dan Verifikasi Mahasiswa).

Setelah selesai, jalankan `flutter analyze` pada file yang dibuat dan jelaskan alur kode dari Screen -> Provider -> Repository secara singkat agar mudah saya pahami sebelum commit."
- **Tindakan Agen:**
  - Membuat kontrak `ReviewCuratorRepository`, model `WarungReview`, serta implementasi `SupabaseReviewCuratorRepository` (cek ulasan user, insert, update, dan penanganan `UNIQUE(warung_id, user_id)` / RLS).
  - Membuat `ReviewCuratorProvider` dengan Dependency Injection, validasi skor/porsi/komentar, dan transisi otomatis ke mode Perbarui Ulasan.
  - Membuat `WriteReviewScreen` sesuai `AppTheme` dengan 4 state wajib (validasi, loading, initial/empty state, error + Coba Lagi).
  - File diubah: `lib/features/review_curator/data/review_curator_repository.dart`, `lib/features/review_curator/providers/review_curator_provider.dart`, `lib/features/review_curator/screens/write_review_screen.dart`, `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md`.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]


## 2026-12-18 | TASK-14 - Daftar Ulasan Warung
- **Prompt Asli:** "Kerjakan HANYA TASK-14 (Screen 14: Daftar Ulasan Warung) untuk Anggota 5 sesuai AGENTS.md, docs/ARCHITECTURE.md, dan docs/TASKS.md. Jangan mengerjakan TASK-15 atau mengubah folder fitur anggota lain.

Ketentuan wajib:
1. Isolasi & Arsitektur: Tetap hanya bekerja di `lib/features/review_curator/` dengan pola `Screen -> Provider -> Abstract Repository` (melengkapi `review_curator_repository.dart`, `review_curator_provider.dart`, dan membuat `screens/warung_reviews_screen.dart`). Dilarang mengimpor Supabase/SQLite di dalam `*_screen.dart`.
2. Fungsionalitas TASK-14:
   - Menerima argumen `warungId` dan `warungName`.
   - Menampilkan seluruh ulasan anak kos pada warung tersebut beserta nama pengulas, skor 1–10, badge label rasa otomatis, dan badge ukuran porsi.
   - Fitur filter/pengurutan ulasan: Terbaru, Skor Tertinggi, dan Skor Terendah.
   - Tombol Edit (mengarah ke `/write-review`) dan Hapus (dengan dialog konfirmasi) HANYA ditampilkan pada ulasan milik user yang sedang login (`user_id == currentUserId`).
   - Tangani kegagalan hapus lintas user dari RLS dengan pesan error ramah pengguna.
3. Standar 4 state wajib: Validasi filter, State Loading saat memuat/menghapus ulasan, Empty State informatif (\"Belum ada ulasan anak kos untuk warung ini\"), dan Pesan Error ramah pengguna + tombol Coba Lagi.
4. Design System wajib (`AppTheme`): Seluruh warna, tipografi Poppins, Card putih radius 16, dan tombol aksi mengacu pada `AppTheme` / `Theme.of(context)` tanpa hardcode warna acak.
5. AI-Log: WAJIB append catatan baru ke `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md` sesuai format AGENTS.md (jangan hapus catatan TASK-13).

Setelah selesai, pastikan `flutter analyze` bersih dan beri ringkasan singkat alur filter & hapus ulasan."
- **Tindakan Agen:**
  - Menambahkan `ReviewSortOrder`, `fetchWarungReviews`, dan `deleteReview` (beserta penanganan penolakan RLS lintas user) pada `ReviewCuratorRepository` & `SupabaseReviewCuratorRepository`.
  - Menambahkan state daftar ulasan, ringkasan rating, validasi filter urutan, pemeriksaan kepemilikan `isOwnReview`, dan `deleteOwnReview` di `ReviewCuratorProvider`.
  - Membuat `WarungReviewsScreen` sesuai `AppTheme` dengan filter urutan, tombol Edit/Hapus khusus ulasan sendiri, dialog konfirmasi, loading, empty state, dan error + Coba Lagi.
  - File diubah: `lib/features/review_curator/data/review_curator_repository.dart`, `lib/features/review_curator/providers/review_curator_provider.dart`, `lib/features/review_curator/screens/warung_reviews_screen.dart`, `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md`.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]


## 2026-12-18 | TASK-15 - Dashboard Moderasi Kurator RLS
- **Prompt Asli:** "Kerjakan HANYA TASK-15 (Screen 15: Dashboard Moderasi Kurator RLS) untuk Anggota 5 sesuai AGENTS.md, docs/ARCHITECTURE.md, dan docs/TASKS.md. Jangan mengubah folder fitur anggota lain.

Ketentuan wajib:
1. Isolasi & Arsitektur: Tetap hanya bekerja di `lib/features/review_curator/` dengan pola `Screen -> Provider -> Abstract Repository` (melengkapi `review_curator_repository.dart`, `review_curator_provider.dart`, dan membuat `screens/curator_moderation_screen.dart`). Dilarang mengimpor Supabase/SQLite di dalam `*_screen.dart`.
2. Fungsionalitas TASK-15:
   - Dashboard khusus peran `KURATOR` (dilindungi RLS Supabase) untuk mengambil dan meninjau antrean warung berstatus `PENDING` beserta daftar `warung_menus`, foto warung, dan patokan alamat kos (`address_landmark`).
   - Fitur memverifikasi atau mengoreksi status `HALAL` / `NON_HALAL` (WAJIB mengunci otomatis `NON_HALAL` jika terdapat menu berjenis `Babi`) dan kewajaran harga sebelum disetujui.
   - Aksi **Approve** (ubah status menjadi `APPROVED`, isi `verified_by`) dan **Reject** (ubah status menjadi `REJECTED`, isi `verified_by` dan `curator_note`).
   - Validasi ketat: `curator_note` WAJIB diisi saat menekan Reject (tidak boleh kosong atau hanya spasi).
3. Standar 4 state wajib: Validasi input (`curator_note` & aturan `Babi -> NON_HALAL`), State Loading saat memuat antrean/memproses keputusan, Empty State saat seluruh antrean `PENDING` sudah bersih, dan Pesan Error ramah pengguna jika akses ditolak oleh RLS (mis. diakses akun `MAHASISWA`) atau koneksi gagal.
4. Design System wajib (`AppTheme`): Background `#FFF4DF`, tombol utama `#F5A623` radius 16, Card putih radius 16, warna hijau `#276749` khusus label Halal/Approve, warna merah `#E94B35` khusus peringatan/Non-Halal/Reject, font Poppins. Dilarang hardcode warna acak.
5. AI-Log: WAJIB append catatan baru ke `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md` sesuai format AGENTS.md.

Setelah selesai, jalankan `flutter analyze` dan jelaskan alur verifikasi RLS Kurator dari UI sampai Repository agar saya siap menjelaskannya saat presentasi tanpa AI."
- **Tindakan Agen:**
  - Menambahkan `PendingWarungMenu`, `PendingWarungSubmission`, `isCurrentUserKurator`, `fetchPendingWarungs`, dan `moderateWarung` (termasuk kunci `Babi -> NON_HALAL` dan error RLS ramah pengguna) pada `review_curator_repository.dart`.
  - Menambahkan state antrean moderasi, validasi `curator_note` & harga, kontrol kunci `Babi -> NON_HALAL`, serta `approveWarung` / `rejectWarung` di `ReviewCuratorProvider`.
  - Membuat `CuratorModerationScreen` sesuai `AppTheme` dengan tinjauan foto/menu/patokan kos, akses ditolak RLS, loading, empty state antrean bersih, dan error + Coba Lagi.
  - File diubah: `lib/features/review_curator/data/review_curator_repository.dart`, `lib/features/review_curator/providers/review_curator_provider.dart`, `lib/features/review_curator/screens/curator_moderation_screen.dart`, `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md`.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
