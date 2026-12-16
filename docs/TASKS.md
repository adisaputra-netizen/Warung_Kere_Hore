# Daftar Pembagian Tugas & Pemetaan 15 Screen Aktif (`TASKS.md`) — Warung Kere Hore

Dokumen ini merupakan acuan kerja resmi tim **Warung Kere Hore** (5 Anggota — UAS Pengembangan Aplikasi Mobile Undiksha). Sesuai kontrak pada `AGENTS.md` dan **Worksheet 11b**:
1. Agen AI **hanya boleh mengerjakan maksimal 1 (satu) ID Task** per prompt (*dilarang one-shot prompt*).
2. Setiap anggota **dilarang mengubah atau menghapus** file di dalam folder `lib/features/` milik anggota lain.
3. Setiap screen wajib mengikuti pola **`Screen -> Provider -> Repository`** serta menangani **Validasi Input, State Loading, Empty State, dan Pesan Error**.
4. Aplikasi memiliki **tepat 15 screen aktif** (`Screen 1` s.d. `Screen 15`, di luar *Splash Screen*), terbagi merata **3 screen aktif per anggota**.
5. Setiap commit wajib memakai **akun GitHub pribadi** di branch masing-masing dengan format menyebut ID Task (contoh: `TASK-01: implementasi login screen dan validasi`).

---

## 1. Identitas Tim, Branch Git, & File AI-Log (Sinkron Form 5)

> *Isi nama, NIM, dan username GitHub seluruh anggota sebelum pengumpulan agar cocok 100% dengan Form 5 & grafik Contributors GitHub.*

| Anggota | Nama & NIM Mahasiswa | Username GitHub | Branch Kerja | Modul (`lib/features/`) | ID Task | File AI-Log |
| :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **Anggota 1 (Ketua)** | Kadek Adi Saputra (`2415051005`) | `@adisaputra-netizen` | `feat/anggota1-auth` | `auth_profile` | `TASK-00`, `TASK-01`–`TASK-03` | `docs/ai-log/2415051005_Kadek_Adi_Saputra.md` |
| **Anggota 2** | I Ketut Darmawan Wirakusuma (`2415051021`) | `@Darmaxfubuki` | `feat/anggota2-budget` | `budget_tracker` | `TASK-04`–`TASK-06` | `docs/ai-log/2415051021_I_Ketut_Darmawan_Wirakusuma.md` |
| **Anggota 3** | Gede Krisna Adi Pramana (`2415051036`) | `@gedek0815-maker` | `feat/anggota3-catalog` | `warung_catalog` | `TASK-07`–`TASK-09` | `docs/ai-log/2415051036_Gede_Krisna_Adi_Pramana.md` |
| **Anggota 4** | Made Dwi Sulaksana (`2415051047`) | `@dwisulaksana-cmyk` | `feat/anggota4-submit` | `warung_submit` | `TASK-10`–`TASK-12` | `docs/ai-log/2415051047_Made_Dwi_Sulaksana.md` |
| **Anggota 5** | Made Darma Krisaryawan (`2415051081`) | `@darmakrisaryawan-sys` | `feat/anggota5-review` | `review_curator` | `TASK-13`–`TASK-15` | `docs/ai-log/2415051081_Made_Darma_Krisaryawan.md` |

---

## 2. Ringkasan Pemetaan 15 Screen Aktif & Urutan Fase Kerja

### Urutan Ketergantungan (*Dependency Order*)
- **Fase 1 (Pondasi & Autentikasi — Wajib Selesai Duluan):** `TASK-00` (Core, `supabase/schema.sql` + *seed data* warung `APPROVED` & `PENDING`, Models, Routes) + **Anggota 1 (`TASK-01` s.d. `TASK-03`)** agar login & peran `MAHASISWA`/`KURATOR` siap dipakai semua anggota.
- **Fase 2 (Pengembangan Paralel 4 Anggota):** **Anggota 2, 3, 4, dan 5** bekerja paralel di branch masing-masing menggunakan *seed data* Supabase tanpa saling menunggu.
- **Fase 3 (Integrasi, Testing, & Rilis):** `TASK-16` (Merge, `flutter analyze`, Automated Test *Fake Repository*) → `TASK-17` (Uji Silang HP Nyata) → `TASK-18` (Build APK, GitHub Releases, Worksheet PDF, Video Demo).

| Anggota | Wilayah Fitur (`lib/features/`) | ID Task | Nomor & Nama Screen Aktif | User Story | Status |
| :---: | :--- | :---: | :--- | :---: | :---: |
| **Ketua** | `lib/core/` & `supabase/` | `TASK-00` | *(Non-Screen)* Pondasi Core, SQL Schema & Seed Data, Models, Routes | `SETUP` | `[~]` |
| **Anggota 1** | `auth_profile` | `TASK-01` | **Screen 1:** Login | `US-01` | `[ ]` |
| **Anggota 1** | `auth_profile` | `TASK-02` | **Screen 2:** Register (Lokasi Kos & Role) | `US-01` | `[ ]` |
| **Anggota 1** | `auth_profile` | `TASK-03` | **Screen 3:** Profil & About 5 NIM | `US-01` | `[ ]` |
| **Anggota 2** | `budget_tracker` | `TASK-04` | **Screen 4:** Kalkulator Saldo Harian (*Smart Budget Matcher*) | `US-02` | `[ ]` |
| **Anggota 2** | `budget_tracker` | `TASK-05` | **Screen 5:** Catat Pengeluaran Makan Harian (SQLite) | `US-02` | `[ ]` |
| **Anggota 2** | `budget_tracker` | `TASK-06` | **Screen 6:** Riwayat & Rekap Saldo Harian | `US-02` | `[ ]` |
| **Anggota 3** | `warung_catalog` | `TASK-07` | **Screen 7:** Beranda & Eksplorasi Warung | `US-03` | `[ ]` |
| **Anggota 3** | `warung_catalog` | `TASK-08` | **Screen 8:** Filter Ketat Berlapis | `US-03` | `[ ]` |
| **Anggota 3** | `warung_catalog` | `TASK-09` | **Screen 9:** Detail Warung, Menu & Rata-rata Rating | `US-03` | `[ ]` |
| **Anggota 4** | `warung_submit` | `TASK-10` | **Screen 10:** Form Tambah Warung & Foto Kamera | `US-04` | `[ ]` |
| **Anggota 4** | `warung_submit` | `TASK-11` | **Screen 11:** Pemilih Titik GPS & Patokan Alamat Kos | `US-04` | `[ ]` |
| **Anggota 4** | `warung_submit` | `TASK-12` | **Screen 12:** Draft Warung Offline (SQLite) & Status Pengajuan | `US-04` | `[ ]` |
| **Anggota 5** | `review_curator` | `TASK-13` | **Screen 13:** Form Tulis Review Anak Kos (Skor 1-10 & Ukuran Porsi) | `US-05` | `[ ]` |
| **Anggota 5** | `review_curator` | `TASK-14` | **Screen 14:** Daftar Ulasan Warung | `US-05` | `[ ]` |
| **Anggota 5** | `review_curator` | `TASK-15` | **Screen 15:** Dashboard Moderasi Kurator (RLS) | `US-05` | `[ ]` |
| **Semua** | `test/` & `lib/main.dart` | `TASK-16` | *(Non-Screen)* Integrasi Branch, `flutter analyze`, & Automated Test | `QA` | `[ ]` |
| **Semua** | Perangkat Android Nyata | `TASK-17` | *(Non-Screen)* Uji Silang Ponsel Nyata (Positif & Negatif) | `QA` | `[ ]` |
| **Ketua + Tim** | GitHub Releases & `docs/` | `TASK-18` | *(Non-Screen)* Rilis `app-release.apk`, PDF Form 1–6, & Video Demo | `RELEASE` | `[ ]` |

### Definition of Done (DoD) Standar Setiap Task (`TASK-01` s.d. `TASK-15`)
- [ ] Mematuhi `Screen -> Provider -> Abstract Repository` (0 import Supabase/SQLite di `*_screen.dart`).
- [ ] Menangani 4 state wajib: Validasi Input, Loading, Empty State, dan Pesan Error ramah pengguna.
- [ ] Lulus seluruh poin **Kriteria Uji** (kasus positif & negatif) pada perangkat/emulator.
- [ ] `flutter analyze` bersih (0 error, 0 warning baru).
- [ ] Riwayat prompt & verifikasi mahasiswa tercatat di `docs/ai-log/<NIM_atau_Nama>.md`.
- [ ] Commit menggunakan akun GitHub pribadi dengan awalan ID Task, dan pemilik kode siap menjelaskan + mengubah kode tanpa AI saat sidang.

---

## 3. Rincian Pondasi Bersama (`TASK-00` — Non-Screen Aktif)

#### `TASK-00` — Pondasi Core, Skema SQL + Seed Data, Model Bersama, & Kontrak Route
- **Penanggung Jawab:** Anggota 1 (Ketua — Kadek Adi Saputra / `2415051005`)
- **Status Saat Ini (`[~]`):** File awal `env_config.dart`, `app_constants.dart`, `sqlite_helper.dart` (v1), dan `main.dart` sudah dibuat, namun masih perlu disempurnakan agar siap dipakai paralel oleh 5 anggota:
  - Lengkapi `lib/main.dart` dengan *AuthGate* + *BottomNavigationBar Shell* serta registrasi provider dan named routes.
  - Tingkatkan `lib/core/database/sqlite_helper.dart` ke versi 2 untuk menambahkan kolom `user_id` pada 3 tabel lokal.
  - Buat file `supabase/schema.sql` lengkap (DDL 4 tabel, constraint `score <-> taste_label`, RLS termasuk kunci kolom `role`, Storage bucket `warung-photos`, dan **seed data** minimal 5 warung `APPROVED` + 2 warung `PENDING`).
  - Buat model data bersama di `lib/core/models/` dan daftar named route di `lib/core/routes/app_routes.dart`.
  - Daftarkan izin Android (`INTERNET`, `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`) di `AndroidManifest.xml`.
- **Kriteria Uji:** `flutter analyze` bersih; aplikasi berjalan dengan `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` dan gagal ramah jika `--dart-define` kosong; script `supabase/schema.sql` berhasil dieksekusi di SQL Editor Supabase.

---

## 4. Rincian Tugas 15 Screen Aktif Per Anggota

### Anggota 1 — Kadek Adi Saputra (`2415051005`) — Modul `lib/features/auth_profile/` (`US-01`)

#### `TASK-01` — Screen 1: Login
- **Lapisan File:**
  - `lib/features/auth_profile/screens/login_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form autentikasi email & kata sandi via Supabase Auth (`AuthRepository`).
  - Validasi format email & panjang minimal kata sandi (`>= 6` karakter), indikator loading saat login, penanganan sesi belum login, serta pesan error ramah pengguna bila kredensial salah atau koneksi gagal.
- **Kriteria Uji:**
  - *(Positif)* Login akun `MAHASISWA` dan `KURATOR` berhasil masuk ke Main Shell dengan data `UserProfile` terbaca.
  - *(Negatif)* Email kosong/format salah ditolak form; password salah menampilkan pesan error ramah tanpa *crash*.

#### `TASK-02` — Screen 2: Register (Lokasi Kos & Role)
- **Lapisan File:**
  - `lib/features/auth_profile/screens/register_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form pendaftaran: Nama Lengkap, Email, Kata Sandi, **Lokasi Kos di Singaraja** (`AppConstants.kosAreas` + detail opsional), dan pilihan **Role** (`MAHASISWA` / `KURATOR`) yang disimpan ke tabel `profiles`.
  - Validasi seluruh input wajib terisi (tidak boleh spasi kosong), state loading saat registrasi, default/empty state pilihan kawasan kos, dan pesan error jelas jika email sudah terdaftar.
- **Kriteria Uji:**
  - *(Positif)* Registrasi baru membuat akun di Supabase Auth sekaligus 1 baris profil lengkap di `profiles`.
  - *(Negatif)* Input spasi kosong ditolak validasi; email duplikat menampilkan pesan error ramah pengguna.

#### `TASK-03` — Screen 3: Profil & About 5 NIM
- **Lapisan File:**
  - `lib/features/auth_profile/screens/profile_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan data pengguna aktif (nama, email, lokasi kos, badge `Mahasiswa` / `Kurator`), fitur edit nama & lokasi kos (tanpa mengubah `role`), tombol pintas ke `/curator-moderation` khusus `KURATOR`, tombol pintas ke `/warung-drafts`, kartu **About Tim Pengembang (5 Nama, 5 NIM, dan daftar 3 screen milik masing-masing anggota)**, serta tombol Logout.
  - Validasi form edit profil, state loading saat muat/simpan, empty state jika profil belum sinkron, dan pesan error saat gagal update.
- **Kriteria Uji:**
  - *(Positif)* Edit `kos_location` tersimpan ke Supabase; tombol Dashboard Kurator hanya muncul untuk akun `KURATOR`; halaman About memuat lengkap 5 Nama, 5 NIM, dan daftar screen tiap anggota.
  - *(Negatif)* Nama kosong ditolak validasi; akun `MAHASISWA` tidak melihat pintasan Kurator dan upaya update `role` ditolak RLS.

---

### Anggota 2 — I Ketut Darmawan Wirakusuma (`2415051021`) — Modul `lib/features/budget_tracker/` (`US-02`)

#### `TASK-04` — Screen 4: Kalkulator Saldo Harian (*Smart Budget Matcher*)
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/budget_calculator_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Input saldo makan harian (Rp) dan target frekuensi makan (`>= 1`) yang disimpan (*upsert*) ke SQLite `daily_budgets` untuk `user_id` aktif & tanggal hari ini, menampilkan batas harga per porsi (`Rp10.000/porsi`), serta tombol pintas menyaring katalog warung sesuai batas porsi.
  - Validasi nominal saldo `> 0` dan target makan `>= 1`, state loading saat membaca/menyimpan SQLite, empty state saat anggaran hari ini belum diatur, dan pesan error bila operasi SQLite gagal.
- **Kriteria Uji:**
  - *(Positif)* Input `Rp20.000` untuk `2x` makan menghasilkan `Rp10.000/porsi`, tetap tersimpan saat mode pesawat (*airplane mode*) dan saat aplikasi dibuka ulang.
  - *(Negatif)* Input `0`, angka negatif, atau huruf ditolak validasi; ganti akun lain di HP yang sama tidak menampilkan budget milik akun pertama.

#### `TASK-05` — Screen 5: Catat Pengeluaran Makan Harian (SQLite)
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/add_expense_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form pencatatan pengeluaran makan offline ke SQLite `daily_expenses` (nama warung, nama menu, nominal, sesi makan `Sarapan`/`Makan Siang`/`Makan Malam`/`Jajan`, catatan) disertai kalkulasi ulang sisa saldo dan batas porsi berikutnya (sesi `Jajan` hanya mengurangi sisa saldo, bukan sisa target makan utama).
  - Validasi input nominal `> 0` & nama warung/menu tidak kosong, state loading saat menyimpan, empty state daftar pengeluaran hari ini, serta peringatan jelas saat *overbudget* (`Sisa Saldo < 0`) atau error SQLite.
- **Kriteria Uji:**
  - *(Positif)* Mencatat makan Rp12.000 dari saldo Rp20.000 (target 2x) mengubah sisa saldo menjadi Rp8.000 & batas makan berikutnya Rp8.000; mencatat `Jajan` Rp3.000 mengurangi saldo tanpa mengurangi jatah makan utama.
  - *(Negatif)* Pengeluaran melebihi saldo tetap tersimpan sambil menampilkan peringatan defisit (*overbudget*); berjalan normal tanpa internet.

#### `TASK-06` — Screen 6: Riwayat & Rekap Saldo Harian
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/budget_history_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan daftar riwayat harian dari gabungan `daily_budgets` & `daily_expenses` milik `user_id` aktif (status *Hemat* / *Pas* / *Overbudget*, filter rentang tanggal, dan hapus transaksi salah input dengan konfirmasi).
  - Validasi rentang tanggal (`tanggal mulai <= tanggal akhir`), state loading saat query SQLite, empty state saat belum ada riwayat, dan pesan error bila pembacaan lokal gagal.
- **Kriteria Uji:**
  - *(Positif)* Menghapus satu transaksi langsung memperbarui total pengeluaran dan status rekap tanggal tersebut secara offline.
  - *(Negatif)* Rentang tanggal terbalik ditolak validasi; tanggal tanpa data menampilkan empty state informatif.

---

### Anggota 3 — Gede Krisna Adi Pramana (`2415051036`) — Modul `lib/features/warung_catalog/` (`US-03`)

#### `TASK-07` — Screen 7: Beranda & Eksplorasi Warung
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_home_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan katalog publik warung murah Singaraja yang **hanya berstatus `APPROVED`**, kolom pencarian nama/patokan kos, chip pintas *Smart Budget Matcher* (membaca `BudgetProvider.activeMaxPerMeal`), serta badge jelas **Halal / Non-Halal** dan kisaran harga.
  - Validasi/trim kata kunci pencarian, state loading saat fetch Supabase, empty state bila pencarian/filter tidak menemukan hasil, dan pesan error + tombol *Coba Lagi* saat offline.
- **Kriteria Uji:**
  - *(Positif)* Hanya warung `APPROVED` yang tampil; mengaktifkan chip *Smart Budget Matcher* hanya menampilkan warung dengan `price_min <= activeMaxPerMeal`.
  - *(Negatif)* Warung `PENDING` dan `REJECTED` tidak pernah muncul di beranda; saat internet dimatikan tampil pesan error + tombol *Coba Lagi* tanpa *crash*.

#### `TASK-08` — Screen 8: Filter Ketat Berlapis
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_filter_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Layar penyaringan berlapis: **Halal / Non-Halal / Semua**, **Rentang Harga** (`price_min`–`price_max`), **4 Kategori** (`Makanan Berat`, `Lauk/Lalapan`, `Mie/Kuah`, `Minuman/Jajanan`), dan **5 Jenis Bahan** (`Ayam`, `Ikan`, `Babi`, `Tahu/Tempe`, `Sayur`) beserta tombol *Terapkan* & *Reset Filter*.
  - Validasi batas harga minimum `<=` maksimum, state loading saat menerapkan filter, empty state jelas bila kombinasi filter terlalu ketat (mis. `Halal` + `Babi`), dan pesan error jaringan.
- **Kriteria Uji:**
  - *(Positif)* Kombinasi filter (mis. `HALAL` + maks `Rp12.000` + `Ayam`) menyaring daftar warung secara akurat.
  - *(Negatif)* `price_min > price_max` ditolak validasi; kombinasi tanpa hasil menampilkan empty state + tombol *Reset Filter*.

#### `TASK-09` — Screen 9: Detail Warung, Menu & Rata-rata Rating
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_detail_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan detail warung `APPROVED`: foto warung, badge Halal/Non-Halal, patokan alamat kos/gang & koordinat GPS (jika ada), daftar `warung_menus`, rata-rata skor rasa `1–10` + label otomatis (`getRatingLabel`) + ringkasan porsi dari query *read-only* tabel `reviews`, serta tombol ke `/warung-reviews` dan `/write-review`.
  - Validasi `warungId`, state loading saat memuat detail + menu + ringkasan rating, empty state jika belum ada ulasan/menu, dan pesan error ramah jika gagal muat.
- **Kriteria Uji:**
  - *(Positif)* Detail warung menampilkan daftar menu beserta kategori/jenis serta rata-rata skor 1–10 yang akurat; navigasi ke daftar/tulis ulasan mengirim `warungId` dan `warungName` dengan benar.
  - *(Negatif)* Warung tanpa ulasan menampilkan empty state *"Belum ada ulasan"*; `warungId` tidak valid menampilkan pesan error + tombol kembali.

---

### Anggota 4 — Made Dwi Sulaksana (`2415051047`) — Modul `lib/features/warung_submit/` (`US-04`)

#### `TASK-10` — Screen 10: Form Tambah Warung & Foto Kamera
- **Lapisan File:**
  - `lib/features/warung_submit/screens/warung_form_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form input nama warung, status Halal/Non-Halal, daftar menu awal (`warung_menus` dengan nama, harga, kategori, jenis bahan — otomatis menyinkronkan `price_min` & `price_max`), pengambilan foto kamera/galeri (`image_picker` dengan kompresi `maxWidth: 1080`, `imageQuality: 75`), navigasi ke Screen 11 untuk patokan kos/GPS, serta aksi **Kirim Online (`PENDING`)** atau **Simpan Draft Offline**.
  - Validasi ketat: nama tidak boleh kosong/spasi, minimal 1 item menu valid, **otomatis mengunci `NON_HALAL` bila ada menu berjenis `Babi`**, state loading saat kompresi/unggah foto, empty state pratinjau foto & daftar menu, dan pesan error bila kamera/upload gagal.
- **Kriteria Uji:**
  - *(Positif)* Menambah menu berjenis `Babi` otomatis mengunci status menjadi `NON_HALAL`; submit online mengunggah foto ke bucket `warung-photos` dan membuat baris `warungs` berstatus `PENDING` + `warung_menus`.
  - *(Negatif)* Submit tanpa menu atau spasi kosong ditolak; saat internet dimatikan pengguna diarahkan/tersimpan aman ke draft offline SQLite (Screen 12).

#### `TASK-11` — Screen 11: Pemilih Titik GPS & Patokan Alamat Kos
- **Lapisan File:**
  - `lib/features/warung_submit/screens/location_picker_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Mengambil koordinat GPS (`geolocator`) disertai input wajib **Patokan Alamat Kos / Gang** (`address_landmark`), lalu mengembalikan data lokasi ke Screen 10.
  - **Aturan Edge-Case Wajib:** Jika GPS mati atau izin lokasi ditolak, tampilkan peringatan ringan tanpa memblokir pengiriman (`latitude`/`longitude` tetap `null`), namun **validasi tetap mewajibkan `address_landmark` diisi manual**; dilengkapi indikator loading pencarian GPS dan empty state saat koordinat belum diambil.
- **Kriteria Uji:**
  - *(Positif)* Saat GPS aktif & izin diberikan, koordinat terbaca dan dapat disimpan bersama patokan alamat kos.
  - *(Negatif)* Saat izin GPS ditolak atau lokasi dimatikan, aplikasi **tidak crash** dan tetap mengizinkan simpan selama patokan alamat kos terisi; patokan alamat kosong/spasi ditolak validasi.

#### `TASK-12` — Screen 12: Draft Warung Offline (SQLite) & Status Pengajuan
- **Lapisan File:**
  - `lib/features/warung_submit/screens/warung_draft_status_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Dua tab/seksi terpadu milik `user_id` aktif: (1) daftar draft lokal SQLite `offline_warung_drafts` dengan aksi **Sinkronkan ke Supabase**, edit, dan hapus draft; (2) daftar riwayat pengajuan warung milik pengguna di Supabase (`PENDING`, `APPROVED`, `REJECTED` lengkap dengan `curator_note` serta tombol **Ajukan Ulang** untuk yang ditolak).
  - Validasi kelengkapan draft sebelum sinkronisasi, state loading saat sinkronisasi ke cloud, empty state ketika tidak ada draft maupun riwayat, dan pesan error jelas (`last_sync_error`) jika masih offline.
- **Kriteria Uji:**
  - *(Positif)* Draft yang disimpan saat mode pesawat muncul di Screen 12; saat Wi-Fi dinyalakan kembali dan tombol Sinkron ditekan, foto & data terunggah ke Supabase (`PENDING`) lalu draft lokal terhapus otomatis.
  - *(Negatif)* Menekan Sinkron saat masih offline tidak menghapus draft dan menampilkan pesan error ramah; warung `REJECTED` menampilkan `curator_note` dari Kurator.

---

### Anggota 5 — Made Darma Krisaryawan (`2415051081`) — Modul `lib/features/review_curator/` (`US-05`)

#### `TASK-13` — Screen 13: Form Tulis Review Anak Kos (Skor 1-10 & Ukuran Porsi)
- **Lapisan File:**
  - `lib/features/review_curator/screens/write_review_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form ulasan dengan pemilih **Skor `1–10`** yang langsung menampilkan **Label Otomatis** (`9–10 Enak`, `6–8 Lumayan`, `3–5 Kurang Enak`, `1–2 Busuk`), pemilih **Ukuran Porsi** (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`), serta komentar.
  - **Aturan `UNIQUE(warung_id, user_id)`:** Cek apakah user sudah pernah mengulas warung tersebut (otomatis masuk mode **Perbarui Ulasan** atau tangani error duplikasi dengan pesan ramah), validasi skor/porsi/komentar, state loading saat kirim, empty/initial state, dan pesan error RLS/jaringan.
- **Kriteria Uji:**
  - *(Positif)* Memilih skor 9 menampilkan `Enak`, skor 2 menampilkan `Busuk`; submit pertama menyimpan ulasan baru, dan membuka ulang form pada warung yang sama mengarahkan ke pembaruan ulasan milik sendiri.
  - *(Negatif)* Upaya insert ulasan kedua oleh user yang sama pada warung yang sama ditolak constraint `UNIQUE(warung_id, user_id)`; komentar spasi kosong atau skor di luar 1–10 ditolak validasi.

#### `TASK-14` — Screen 14: Daftar Ulasan Warung
- **Lapisan File:**
  - `lib/features/review_curator/screens/warung_reviews_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan seluruh ulasan anak kos pada suatu warung beserta ringkasan skor `1–10`, badge label rasa & porsi, filter/pengurutan ulasan (Terbaru, Skor Tertinggi, Skor Terendah), serta aksi **Edit / Hapus** khusus pada ulasan milik pengguna sendiri.
  - Validasi filter, state loading saat memuat ulasan dari Supabase, empty state informatif (*"Belum ada ulasan anak kos untuk warung ini"*), dan pesan error bila gagal memuat/menghapus.
- **Kriteria Uji:**
  - *(Positif)* Filter urutan mengubah susunan ulasan secara akurat; user dapat menghapus ulasan miliknya sendiri.
  - *(Negatif)* Tombol edit/hapus tidak muncul pada ulasan milik user lain, dan upaya hapus lintas user ditolak oleh policy RLS `reviews`.

#### `TASK-15` — Screen 15: Dashboard Moderasi Kurator (RLS)
- **Lapisan File:**
  - `lib/features/review_curator/screens/curator_moderation_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Dashboard khusus akun `KURATOR` (dilindungi Supabase RLS) untuk meninjau antrean warung `PENDING`, memeriksa foto, daftar menu, patokan alamat kos, **memverifikasi/mengoreksi status Halal/Non-Halal** (mengunci `NON_HALAL` jika ada menu `Babi`) dan kewajaran harga, lalu mengeksekusi **Approve (`APPROVED`)** atau **Reject (`REJECTED`)** dengan `curator_note`.
  - Validasi `curator_note` wajib diisi saat menolak pengajuan, state loading saat memproses keputusan, empty state ketika seluruh antrean `PENDING` sudah bersih, serta pesan error jelas bila pengguna non-kurator ditolak RLS.
- **Kriteria Uji:**
  - *(Positif)* Setelah Kurator menekan **Approve**, warung langsung muncul di Beranda Katalog (Screen 7); setelah **Reject** dengan catatan, warung tampil berstatus `REJECTED` beserta `curator_note` di Screen 12 milik pengaju.
  - *(Negatif)* Menolak tanpa mengisi `curator_note` ditolak validasi; akun `MAHASISWA` yang mencoba mengakses/memodifikasi data moderasi ditolak oleh policy RLS Supabase.

---

## 5. Tugas Integrasi, Pengujian, & Rilis Akhir (Fase 3)

#### `TASK-16` — Integrasi 5 Branch, `flutter analyze`, & Automated Test (*Fake Repository*)
- **Penanggung Jawab:** Seluruh Anggota (dipimpin Ketua)
- **Cakupan:**
  - Merge ke-5 branch fitur ke branch utama (`main`), hubungkan seluruh provider & named route di `lib/main.dart`.
  - Pastikan `flutter analyze` menghasilkan **0 error dan 0 warning**.
  - Buat automated unit/widget test di folder `test/` menggunakan *fake repository* minimal untuk: rumus *Smart Budget Matcher* (termasuk sesi `Jajan` & *overbudget*), pemetaan skor `1–10` ke `taste_label`, aturan kunci `Babi -> NON_HALAL`, dan filter katalog warung.

#### `TASK-17` — Uji Silang di Ponsel Nyata (*Real Device QA Checklist*)
- **Penanggung Jawab:** Seluruh Anggota (uji silang antar-screen)
- **Skenario Wajib Diuji di HP:**
  - [ ] Mode pesawat aktif di Screen 4–6 (budget & pengeluaran SQLite tetap lancar).
  - [ ] Mode pesawat aktif di Screen 10 → tersimpan ke Screen 12 → nyalakan Wi-Fi → sinkron berhasil ke Supabase (`PENDING`).
  - [ ] Tolak izin GPS di Screen 11 → tidak crash & tetap bisa submit selama patokan kos diisi.
  - [ ] Uji 2 akun berbeda di 1 HP (`MAHASISWA` vs `KURATOR`): data SQLite tidak tercampur, `MAHASISWA` tidak bisa approve/ubah role, `KURATOR` bisa approve sehingga warung tampil di Screen 7.
  - [ ] Uji ulasan ganda pada warung yang sama (tertangani oleh `UNIQUE(warung_id, user_id)`).

#### `TASK-18` — Build Rilis APK, GitHub Releases, Worksheet PDF, & Video Demo
- **Penanggung Jawab:** Ketua & Seluruh Anggota
- **Deliverables Wajib (Deadline: Sabtu, 19 Desember 2026 di E-Learning Undiksha):**
  - [ ] Build APK rilis (`flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`), unggah `app-release.apk` v1.0 ke **GitHub Releases**, dan uji instalasi di HP Android.
  - [ ] Lengkapi `README.md`, pastikan seluruh 5 file `docs/ai-log/<NIM_atau_Nama>.md` terisi beserta kolom `Verifikasi Mahasiswa`.
  - [ ] Simpan salinan Form 1–6 di folder `docs/` dan kumpulkan PDF dengan format nama **`UAS_Kelas_KelompokXX_NamaAplikasi.pdf`**.
  - [ ] Rekam video demo aplikasi durasi **5–6 menit** (menunjukkan penyelesaian masalah, cara pembagian task + AI, dan demo singkat bagian tiap anggota).
