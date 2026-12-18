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
