# AGENTS.md — Aturan Wajib Agen AI (Warung Kere Hore)

Dokumen ini mengunci aturan arsitektur, tampilan UI (Design System), keamanan, kolaborasi tim, dan pencatatan log yang **WAJIB** dipatuhi oleh setiap agen AI yang bekerja di repository **Warung Kere Hore** (UAS Pemrograman Mobile Undiksha — Alur Worksheet 11b). Pelanggaran terhadap salah satu aturan di bawah ini tidak diperbolehkan.

---

## 1. Arsitektur Wajib: `Screen -> Provider -> Repository`
- Seluruh alur data dan logika bisnis **wajib** mengikuti pola berlapis:
  - **Screen (`lib/features/<fitur>/screens/*_screen.dart`)**: Hanya bertanggung jawab atas tampilan UI, interaksi pengguna, validasi input, dan membaca/memicu state dari `Provider`.
  - **Provider (`lib/features/<fitur>/providers/*_provider.dart`)**: Mengelola state aplikasi (`ChangeNotifier`) dan menjembatani `Screen` dengan kontrak `Repository` (diinjeksi lewat constructor agar mendukung *fake repository* saat automated test).
  - **Repository (`lib/features/<fitur>/data/*_repository.dart`)**: Satu-satunya lapisan yang diizinkan berkomunikasi dengan sumber data eksternal/lokal (Supabase, SQLite/`sqflite`, kamera, GPS, maupun penyimpanan file).
- **LARANGAN KERAS:** File `*_screen.dart` **DILARANG** memanggil atau mengimpor klien Supabase (`Supabase.instance.client`, dll.) atau database SQLite (`sqflite`) secara langsung.

---

## 2. Standar Kualitas & State Setiap Screen
Setiap screen yang dibuat atau dimodifikasi **wajib** menangani keempat aspek berikut secara eksplisit:
1. **Validasi Input**: Validasi seluruh input form pengguna sebelum dikirim ke `Provider` (mis. field kosong/spasi, format tidak valid, batas nilai, konsistensi `Babi -> NON_HALAL`).
2. **State Loading**: Tampilkan indikator pemuatan (mis. `CircularProgressIndicator` atau tombol nonaktif saat proses berjalan) agar mencegah aksi ganda.
3. **Empty State**: Tampilkan pesan/ilustrasi informatif ketika daftar atau data kosong (bukan layar putih kosong).
4. **Pesan Error**: Tangkap kegagalan proses dan tampilkan pesan error yang jelas dan ramah pengguna (mis. melalui `SnackBar`, teks error inline, atau tombol *Coba Lagi*).

---

## 3. Batasan Pengerjaan Task (`docs/TASKS.md`) & Aturan Emas Pemahaman
- Agen AI **hanya boleh mengerjakan maksimal 1 (satu) ID task** dari `docs/TASKS.md` dalam setiap prompt.
- **DILARANG** melakukan *one-shot prompt* (mengerjakan beberapa ID task atau seluruh fitur sekaligus dalam satu eksekusi prompt).
- Jika pengguna meminta lebih dari satu ID task dalam satu prompt, agen AI wajib menolak mengerjakan sisanya dan meminta pengguna memilih satu ID task terlebih dahulu.
- **Aturan Emas SE:** Jangan pernah meng-commit hasil AI yang belum dipahami mahasiswa. Jika diminta, agen AI wajib menjelaskan kode baris demi baris sebelum mahasiswa melakukan commit.
- **Konvensi Commit Git:** Setiap anggota wajib commit memakai akun GitHub pribadi pada branch masing-masing dengan menyebut ID Task (contoh: `TASK-01: implementasi login screen dan validasi`).

---

## 4. Isolasi Wilayah Kerja Antar Anggota Tim
Struktur fitur pada `lib/features/` dibagi berdasarkan kepemilikan anggota tim:
- `lib/features/auth_profile/` — Anggota 1
- `lib/features/budget_tracker/` — Anggota 2
- `lib/features/warung_catalog/` — Anggota 3
- `lib/features/warung_submit/` — Anggota 4
- `lib/features/review_curator/` — Anggota 5

**ATURAN ISOLASI:**
- **DILARANG** mengubah, memindahkan, atau menghapus file apa pun di dalam folder `lib/features/` milik anggota tim lain.
- Model data bersama (`lib/core/models/`) dan kontrak route (`lib/core/routes/`) dikelola secara terpusat sesuai kesepakatan di `docs/ARCHITECTURE.md`.
- Jika terdapat kebutuhan integrasi lintas fitur, sampaikan kepada pengguna terlebih dahulu tanpa menyentuh folder fitur anggota lain secara sepihak.

---

## 5. Keamanan Konfigurasi & Kredensial (Anti-Hardcode)
- **DILARANG KERAS** melakukan *hardcode* URL backend, token rahasia, password, atau API key di dalam kode sumber maupun berkas log mana pun.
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

## 7. Aturan Wajib Pencatatan AI-Log (Otomatis oleh Agen — Sesuai Worksheet UAS)

Setiap kali selesai mengerjakan satu task, fitur, perbaikan bug, atau perubahan dokumen/file, agen AI **WAJIB** mengikuti aturan berikut:
1. Agen **WAJIB** otomatis menambahkan catatan baru (*append*, jangan hapus catatan lama) ke berkas `docs/ai-log/<NIM_atau_Nama>.md` milik anggota yang sedang bekerja (bukan menumpuk 5 anggota dalam satu file yang sama; daftar nama file tiap anggota tercantum di `docs/TASKS.md`).
2. Isi setiap catatan wajib singkat dan memuat:
   - **Tanggal & ID Task** (misal: `2026-12-16 | TASK-01 - Login Screen`)
   - **Prompt Asli:** *(salin persis perintah pengguna apa adanya, jangan diubah atau diringkas)*
   - **Tindakan Agen:** *(maks. 4 baris: ringkasan solusi & daftar file yang diubah)*
   - **Verifikasi Mahasiswa:** `[diisi mahasiswa setelah cek di HP & paham kodenya]`
3. **Dilarang menulis API key, token, atau password ke dalam ai-log.**

### Contoh Format Entri Log:
```markdown
## 2026-12-16 | TASK-01 - Login Screen
- **Prompt Asli:** "Kerjakan TASK-01 untuk membuat Login Screen dengan validasi email dan password."
- **Tindakan Agen:**
  - Membuat `AuthRepository`, `AuthProvider`, dan `LoginScreen` sesuai pola `Screen -> Provider -> Repository`.
  - Menambahkan validasi input, state loading, empty state, dan pesan error.
  - File diubah: `lib/features/auth_profile/data/auth_repository.dart`, `providers/auth_provider.dart`, `screens/login_screen.dart`.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
```
