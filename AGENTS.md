# AGENTS.md — Aturan Wajib Agen AI (Warung Kere Hore)

Dokumen ini mengunci aturan arsitektur, tampilan UI (Design System), keamanan, kolaborasi tim, dan pencatatan log yang **WAJIB** dipatuhi oleh setiap agen AI yang bekerja di repository **Warung Kere Hore** (UAS Pemrograman Mobile). Pelanggaran terhadap salah satu aturan di bawah ini tidak diperbolehkan.

---

## 1. Arsitektur Wajib: `Screen -> Provider -> Repository`
- Seluruh alur data dan logika bisnis **wajib** mengikuti pola berlapis:
  - **Screen (`lib/features/<fitur>/screens/*_screen.dart`)**: Hanya bertanggung jawab atas tampilan UI, interaksi pengguna, dan membaca/memicu state dari `Provider`.
  - **Provider (`lib/features/<fitur>/providers/*_provider.dart`)**: Mengelola state aplikasi (`ChangeNotifier`) dan menjembatani `Screen` dengan `Repository`.
  - **Repository (`lib/features/<fitur>/data/*_repository.dart`)**: Satu-satunya lapisan yang diizinkan berkomunikasi dengan sumber data eksternal/lokal (Supabase, SQLite/`sqflite`, GPS, maupun penyimpanan file).
- **LARANGAN KERAS:** File `*_screen.dart` **DILARANG** memanggil atau mengimpor klien Supabase (`Supabase.instance.client`, dll.) atau database SQLite (`sqflite`) secara langsung.

---

## 2. Standar Kualitas & State Setiap Screen
Setiap screen yang dibuat atau dimodifikasi **wajib** menangani keempat aspek berikut secara eksplisit:
1. **Validasi Input**: Validasi seluruh input form pengguna sebelum dikirim ke `Provider` (mis. field kosong, format tidak valid, batas nilai).
2. **State Loading**: Tampilkan indikator pemuatan (mis. `CircularProgressIndicator` atau tombol nonaktif saat proses berjalan) agar mencegah aksi ganda.
3. **Empty State**: Tampilkan pesan/ilustrasi informatif ketika daftar atau data kosong (bukan layar putih kosong).
4. **Pesan Error**: Tangkap kegagalan proses dan tampilkan pesan error yang jelas dan ramah pengguna (mis. melalui `SnackBar`, teks error inline, atau tombol coba lagi).

---

## 3. Batasan Pengerjaan Task (`docs/TASKS.md`)
- Agen AI **hanya boleh mengerjakan maksimal 1 (satu) ID task** dari `docs/TASKS.md` dalam setiap prompt.
- **DILARANG** melakukan *one-shot prompt* (mengerjakan beberapa ID task atau seluruh fitur sekaligus dalam satu eksekusi prompt).
- Jika pengguna meminta lebih dari satu ID task dalam satu prompt, agen AI wajib menolak mengerjakan sisanya dan meminta pengguna memilih satu ID task terlebih dahulu.

---

## 4. Isolasi Wilayah Kerja Antar Anggota Tim
Struktur fitur pada `lib/features/` dibagi berdasarkan kepemilikan anggota tim:
- `lib/features/auth_profile/`
- `lib/features/budget_tracker/`
- `lib/features/warung_catalog/`
- `lib/features/warung_submit/`
- `lib/features/review_curator/`

**ATURAN ISOLASI:**
- **DILARANG** mengubah, memindahkan, atau menghapus file apa pun di dalam folder `lib/features/` milik anggota tim lain.
- Jika terdapat kebutuhan integrasi lintas fitur, sampaikan kepada pengguna terlebih dahulu tanpa menyentuh folder fitur anggota lain secara sepihak.

---

## 5. Keamanan Konfigurasi & Kredensial (Anti-Hardcode)
- **DILARANG KERAS** melakukan *hardcode* URL backend, token rahasia, atau API key di dalam kode sumber mana pun.
- Kredensial Supabase **wajib** dibaca hanya melalui `--dart-define` menggunakan:
  ```dart
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  ```

---

## 6. Standar UI & Design System Wajib (`lib/core/theme/app_theme.dart`)
Seluruh 15 screen aktif dari 5 anggota tim **wajib** menerapkan Design System **"Playful Street Food: Modern Affordable Culinary Finder"** (Slogan: *"Dompet Tipis, Perut Tetap Happy!"*) secara seragam:
- **Background Utama**: Background utama setiap screen wajib berwarna krem (`#FFF4DF` / `AppTheme.backgroundColor`).
- **Tombol Aksi Utama**: Tombol aksi utama wajib berwarna oranye (`#F5A623` / `AppTheme.primaryColor`) dengan `borderRadius: 16` (`AppTheme.defaultRadius`).
- **Aturan Semantik Warna Aksen**:
  - Warna merah (`#E94B35` / `AppTheme.secondaryColor`) **hanya** dipakai untuk aksen penting, notifikasi peringatan, dan label **Non-Halal**.
  - Warna hijau tua (`#276749` / `AppTheme.accentColor`) dipakai untuk label **Halal** dan indikator **saldo aman**.
- **Gaya Card**: Semua `Card` wajib berwarna putih (`#FFFFFF` / `AppTheme.cardColor`) dengan `borderRadius: 16` (`AppTheme.defaultRadius`).
- **Tipografi & Ikonografi**: Seluruh teks wajib menggunakan font **Poppins** (`Theme.of(context).textTheme`) dengan warna dasar cokelat gelap (`#332B24` / `AppTheme.textPrimaryColor`) dan ikon bergaya *rounded outline* (`Icons.*_rounded` / `Icons.*_outlined`).
- **Larangan Hardcode Warna**: **DILARANG** meng-hardcode warna acak di file `*_screen.dart`; seluruh warna wajib mengacu pada `AppTheme` atau `Theme.of(context)`.

---

## 7. Auto AI Log Wajib (`docs/ai-logs/anggota-1.md`)
Setiap kali agen AI **menjalankan perintah terminal** atau **membuat/mengubah/menghapus file**, agen AI **WAJIB** langsung menambahkan catatan baru ke dalam file `docs/ai-logs/anggota-1.md` sebelum mengakhiri respons.

Setiap entri log wajib memuat:
1. **Stempel Waktu (Timestamp)**: Tanggal dan waktu lokal eksekusi (format ISO-8601 atau `YYYY-MM-DD HH:mm:ss`).
2. **ID Task**: ID task dari `docs/TASKS.md` yang sedang dikerjakan (atau `SETUP` jika tahap persiapan awal).
3. **Ringkasan Prompt Asli**: Intisari instruksi yang diberikan oleh pengguna pada giliran tersebut.
4. **Daftar File yang Diubah / Perintah yang Dijalankan**: Rincian path file yang dibuat/diubah/dihapus beserta perintah penting yang dijalankan.

### Contoh Format Entri Log:
```markdown
## [YYYY-MM-DD HH:mm:ss] - Task: <ID_TASK>
- **Ringkasan Prompt Asli:** <ringkasan singkat prompt pengguna>
- **Perintah Dijalankan:** `<perintah jika ada>`
- **File yang Diubah/Dibuat:**
  - `path/ke/file_1.dart`
  - `path/ke/file_2.dart`
```
