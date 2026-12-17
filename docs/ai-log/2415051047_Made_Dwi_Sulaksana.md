## 2026-12-17 | TASK-10 - Form Tambah Warung & Foto Kamera
- **Prompt Asli:** "Tolong baca AGENTS.md, docs/TASKS.md, dan lib/core/ terlebih dahulu.

Kerjakan HANYA TASK-10 (Screen 10: Form Tambah Warung & Foto Kamera) untuk Anggota 4 (Made Dwi Sulaksana / 2415051047).
Ketentuan wajib sesuai AGENTS.md:
1. Ikuti pola arsitektur Screen -> Provider -> Repository di dalam folder lib/features/warung_submit/ saja (JANGAN sentuh folder fitur anggota lain).
2. File yang dibuat/diubah:
  - lib/features/warung_submit/data/warung_submit_repository.dart
  - lib/features/warung_submit/providers/warung_submit_provider.dart
  - lib/features/warung_submit/screens/warung_form_screen.dart
3. Fitur TASK-10:
  - Form input nama warung, status Halal/Non-Halal, dan daftar menu awal (nama, harga, kategori, jenis bahan; otomatis sinkronkan price_min & price_max).
  - Aturan wajib: jika ada menu berjenis "Babi", otomatis kunci status menjadi NON_HALAL.
  - Ambil foto dari kamera/galeri (image_picker, kompresi maxWidth: 1080, imageQuality: 75).
  - Tombol navigasi ke Screen 11 untuk patokan kos/GPS.
  - Aksi Kirim Online (PENDING) ke bucket warung-photos & tabel warungs + warung_menus, atau Simpan Draft Offline.
4. Tangani 4 state wajib: Validasi Input, Loading, Empty State, dan Pesan Error ramah pengguna.
5. Gunakan Design System dari lib/core/theme/app_theme.dart (background krem #FFF4DF, tombol oranye #F5A623 radius 16, card putih radius 16, Halal hijau #276749, Non-Halal merah #E94B35, font Poppins, ikon rounded). Jangan hardcode warna atau API key.
6. Setelah selesai, WAJIB append catatan prompt & tindakan agen ke docs/ai-log/2415051047_Made_Dwi_Sulaksana.md sesuai format AGENTS.md."
- **Tindakan Agen:**
  - Membuat repository, provider, dan form TASK-10; data online dikirim sebagai `PENDING`, draft lokal diisolasi berdasarkan akun, dan menu Babi memaksa `NON_HALAL`.
  - Menambahkan pratinjau foto, validasi, loading, empty state menu/foto, input patokan/GPS, dan pesan hasil yang ramah.
  - File diubah: `lib/features/warung_submit/data/warung_submit_repository.dart`, `lib/features/warung_submit/providers/warung_submit_provider.dart`, `lib/features/warung_submit/screens/warung_form_screen.dart`, `docs/ai-log/2415051047_Made_Dwi_Sulaksana.md`.
- **Verifikasi Mahasiswa:** Sudah diverifikasi dengan `flutter analyze lib/features/warung_submit` (0 error) dan diuji langsung di HP TECNO KJ7 (Android 14). Pengambilan foto dari kamera/galeri berfungsi dengan baik, validasi form berjalan, dan aturan penguncian status `NON_HALAL` saat ada menu berjenis `Babi` sudah sesuai.

## 2026-12-17 | TASK-11 - Pemilih Titik GPS & Patokan Alamat Kos
- **Prompt Asli:** "Tolong baca AGENTS.md, docs/TASKS.md, dan file yang sudah ada di lib/features/warung_submit/ terlebih dahulu.

Kerjakan HANYA TASK-11 (Screen 11: Pemilih Titik GPS & Patokan Alamat Kos) untuk Anggota 4 (Made Dwi Sulaksana / 2415051047).
Ketentuan wajib sesuai AGENTS.md:
1. Ikuti pola arsitektur Screen -> Provider -> Repository di dalam folder lib/features/warung_submit/ saja (JANGAN sentuh folder fitur anggota lain).
2. File yang dibuat/diubah:
  - lib/features/warung_submit/data/warung_submit_repository.dart (tambahkan fungsi pengambilan koordinat GPS via geolocator)
  - lib/features/warung_submit/providers/warung_submit_provider.dart (tambahkan state lokasi, loading GPS, dan error lokasi)
  - lib/features/warung_submit/screens/location_picker_screen.dart (file baru)
3. Fitur TASK-11:
  - Ambil koordinat GPS menggunakan package geolocator.
  - Input wajib Patokan Alamat Kos / Gang (address_landmark).
  - Kembalikan data lokasi (latitude, longitude, address_landmark) ke Screen 10 saat disimpan.
4. Aturan Edge-Case Wajib:
  - Jika GPS mati atau izin lokasi ditolak, JANGAN crash dan JANGAN blokir pengguna (biarkan latitude/longitude tetap null), tampilkan peringatan ringan yang ramah.
  - Validasi tetap WAJIB menolak jika Patokan Alamat Kos/Gang kosong atau hanya spasi.
  - Tangani state loading saat mencari GPS, empty state saat koordinat belum diambil, dan pesan error ramah pengguna.
5. Gunakan Design System dari lib/core/theme/app_theme.dart (background krem #FFF4DF, tombol oranye #F5A623 radius 16, card putih radius 16, font Poppins, ikon rounded). Jangan hardcode warna atau API key.
6. Setelah selesai, WAJIB append catatan prompt & tindakan agen ke docs/ai-log/2415051047_Made_Dwi_Sulaksana.md sesuai format AGENTS.md (jangan hapus catatan TASK-10)."
- **Tindakan Agen:**
  - Menambahkan pengambilan GPS melalui repository dan state koordinat, loading, serta pesan kegagalan di provider.
  - Membuat Screen 11 dengan input patokan wajib, empty state koordinat, dan penyimpanan manual yang tetap aktif saat GPS/izin tidak tersedia.
  - File diubah: `lib/features/warung_submit/data/warung_submit_repository.dart`, `lib/features/warung_submit/providers/warung_submit_provider.dart`, `lib/features/warung_submit/screens/location_picker_screen.dart`, `docs/ai-log/2415051047_Made_Dwi_Sulaksana.md`.
- **Verifikasi Mahasiswa:** Sudah diverifikasi dengan `flutter analyze lib/features/warung_submit` (0 error) dan diuji langsung di HP TECNO KJ7 (Android 14). Saat GPS mati atau lokasi tidak ditemukan, aplikasi tidak crash dan menampilkan pesan ramah; patokan alamat tetap wajib diisi sebelum disimpan.

## 2026-12-17 | TASK-12 - Draft Warung Offline & Status Pengajuan
- **Prompt Asli:** "Tolong baca AGENTS.md, docs/TASKS.md, dan file yang sudah ada di lib/features/warung_submit/ terlebih dahulu.

Kerjakan HANYA TASK-12 (Screen 12: Draft Warung Offline (SQLite) & Status Pengajuan) untuk Anggota 4 (Made Dwi Sulaksana / 2415051047).
Ketentuan wajib sesuai AGENTS.md:
1. Ikuti pola arsitektur Screen -> Provider -> Repository di dalam folder lib/features/warung_submit/ saja (JANGAN sentuh folder fitur anggota lain).
2. File yang dibuat/diubah:
  - lib/features/warung_submit/data/warung_submit_repository.dart (tambahkan fungsi baca/hapus draft SQLite per user_id, sinkronisasi draft ke Supabase bucket warung-photos + tabel warungs/warung_menus, serta ambil riwayat pengajuan milik user)
  - lib/features/warung_submit/providers/warung_submit_provider.dart (tambahkan state list draft, list riwayat pengajuan, loading sinkronisasi, dan error last_sync_error)
  - lib/features/warung_submit/screens/warung_draft_status_screen.dart (file baru)
3. Fitur TASK-12:
  - Dua tab/seksi terpadu milik user_id aktif:
     (1) Daftar draft lokal SQLite offline_warung_drafts dengan aksi Sinkronkan ke Supabase, edit, dan hapus draft.
     (2) Daftar riwayat pengajuan warung di Supabase (PENDING, APPROVED, REJECTED lengkap dengan curator_note serta tombol Ajukan Ulang untuk yang ditolak).
- Jika sinkronisasi berhasil, unggah foto & data ke Supabase (PENDING) lalu hapus draft lokal otomatis.
4. Aturan Edge-Case Wajib:
- Jika menekan Sinkron saat offline atau gagal, JANGAN hapus draft lokal dan tampilkan pesan error ramah (last_sync_error).
  - Validasi kelengkapan draft sebelum sinkronisasi.
  - Tangani state loading, empty state saat belum ada draft/riwayat, dan pesan error ramah pengguna.
5. Gunakan Design System dari lib/core/theme/app_theme.dart (background krem #FFF4DF, tombol oranye #F5A623 radius 16, card putih radius 16, Halal hijau #276749, Non-Halal/Peringatan merah #E94B35, font Poppins, ikon rounded). Jangan hardcode warna atau API key.
6. Setelah selesai, WAJIB append catatan prompt & tindakan agen ke docs/ai-log/2415051047_Made_Dwi_Sulaksana.md sesuai format AGENTS.md (jangan hapus catatan TASK-10 dan TASK-11)."
- **Tindakan Agen:**
  - Menambahkan pembacaan, penghapusan, validasi, serta sinkronisasi draft per akun; draft hanya terhapus setelah pengajuan cloud berhasil dan kegagalan dicatat pada `last_sync_error`.
  - Membuat Screen 12 dengan tab Draft Offline dan Riwayat, status kurator, aksi edit/hapus/sinkron, ajukan ulang, loading, empty state, dan pesan error.
  - File diubah: `lib/features/warung_submit/data/warung_submit_repository.dart`, `lib/features/warung_submit/providers/warung_submit_provider.dart`, `lib/features/warung_submit/screens/warung_draft_status_screen.dart`, `docs/ai-log/2415051047_Made_Dwi_Sulaksana.md`.
- **Verifikasi Mahasiswa:** Sudah diverifikasi dengan `flutter analyze lib/features/warung_submit` (0 error) dan diuji di HP TECNO KJ7 (Android 14). Pengamanan sesi akun berjalan (pesan meminta masuk kembali muncul saat belum login). Catatan visual untuk integrasi: kontras teks/ikon tab tidak aktif pada AppBar oranye perlu diperjelas agar lebih terbaca.