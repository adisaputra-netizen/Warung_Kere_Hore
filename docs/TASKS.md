# Daftar Pembagian Tugas & Pemetaan 15 Screen Aktif (`TASKS.md`) — Warung Kere Hore

Dokumen ini merupakan acuan kerja resmi tim **Warung Kere Hore** (5 Anggota). Sesuai aturan wajib pada `AGENTS.md`:
1. Agen AI **hanya boleh mengerjakan maksimal 1 (satu) ID Task** per prompt (*dilarang one-shot prompt*).
2. Setiap anggota **dilarang mengubah atau menghapus** file di dalam folder `lib/features/` milik anggota lain.
3. Setiap screen wajib mengikuti pola **`Screen -> Provider -> Repository`** serta menangani **Validasi Input, State Loading, Empty State, dan Pesan Error**.
4. Aplikasi memiliki **tepat 15 screen aktif** (`Screen 1` s.d. `Screen 15`, di luar *Splash Screen*), terbagi merata **3 screen aktif per anggota**.

---

## Ringkasan Pemetaan 15 Screen Aktif

| Anggota | Wilayah Fitur (`lib/features/`) | ID Task | Nomor & Nama Screen Aktif | User Story | Status |
| :---: | :--- | :---: | :--- | :---: | :---: |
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

> **Catatan Pondasi Core & Splash Screen (`TASK-00` — Non-Screen Aktif):**
> Setup bersama pada `lib/core/config/` (Supabase `--dart-define`), `lib/core/constants/`, `lib/core/database/` (inisialisasi 3 tabel SQLite `daily_budgets`, `daily_expenses`, `offline_warung_drafts`), serta *Splash Screen* / *App Shell* di `lib/main.dart` dikategorikan sebagai `TASK-00` dan **tidak dihitung** ke dalam 15 screen aktif di atas.

---

## Rincian Tugas Per Anggota

### Anggota 1 — Modul `lib/features/auth_profile/` (`US-01`)

#### `TASK-01` — Screen 1: Login
- **Lapisan File:**
  - `lib/features/auth_profile/screens/login_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form autentikasi email dan kata sandi melalui Supabase Auth (via `AuthRepository`).
  - Validasi format email & panjang minimal kata sandi, indikator loading saat proses login, penanganan sesi kosong/belum login, serta pesan error ramah pengguna bila kredensial salah atau jaringan bermasalah.

#### `TASK-02` — Screen 2: Register (Lokasi Kos & Role)
- **Lapisan File:**
  - `lib/features/auth_profile/screens/register_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form pendaftaran akun baru meliputi Nama Lengkap, Email, Kata Sandi, **Lokasi Kos di Singaraja** (`kos_location`), serta pilihan **Role** (`MAHASISWA` / `KURATOR`) yang disimpan ke tabel `profiles`.
  - Validasi seluruh input wajib terisi, state loading saat registrasi, empty/default pilihan kawasan kos bila daftar referensi belum dipilih, serta pesan error bila email sudah terdaftar.

#### `TASK-03` — Screen 3: Profil & About 5 NIM
- **Lapisan File:**
  - `lib/features/auth_profile/screens/profile_screen.dart`
  - `lib/features/auth_profile/providers/auth_provider.dart`
  - `lib/features/auth_profile/data/auth_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan data pengguna aktif (nama, email, lokasi kos, badge peran `Mahasiswa` / `Kurator`), fitur edit lokasi kos/nama, tombol pintas menuju Dashboard Moderasi khusus `KURATOR`, kartu **About Tim Pengembang (5 Nama & 5 NIM)**, serta tombol Logout.
  - Validasi form pembaruan profil, indikator loading saat memuat/menyimpan profil, empty state jika data profil belum sinkron, dan pesan error saat gagal memperbarui data.

---

### Anggota 2 — Modul `lib/features/budget_tracker/` (`US-02`)

#### `TASK-04` — Screen 4: Kalkulator Saldo Harian (Smart Budget Matcher)
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/budget_calculator_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Input saldo makan harian (Rp) dan target frekuensi makan harian (misal `Rp20.000` untuk `2x` makan -> batas `Rp10.000/porsi`), disimpan ke tabel SQLite `daily_budgets`, serta menampilkan kecocokan batas harga porsi untuk penyaringan warung.
  - Validasi nominal saldo `> 0` dan target makan `>= 1`, state loading saat membaca/menyimpan SQLite, empty state saat anggaran hari ini belum diatur, serta pesan error bila operasi database gagal.

#### `TASK-05` — Screen 5: Catat Pengeluaran Makan Harian (SQLite)
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/add_expense_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form pencatatan pengeluaran makan offline ke tabel SQLite `daily_expenses` (nama warung, nama menu, nominal pengeluaran, waktu makan, catatan) disertai kalkulasi ulang sisa saldo dan batas porsi berikutnya secara otomatis.
  - Validasi input nominal & nama menu/warung, indikator loading saat menyimpan transaksi, empty state daftar pengeluaran hari berjalan bila belum ada catatan makan, serta peringatan jelas ketika pengeluaran melampaui sisa saldo (*overbudget*) atau terjadi error SQLite.

#### `TASK-06` — Screen 6: Riwayat & Rekap Saldo Harian
- **Lapisan File:**
  - `lib/features/budget_tracker/screens/budget_history_screen.dart`
  - `lib/features/budget_tracker/providers/budget_provider.dart`
  - `lib/features/budget_tracker/data/budget_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan daftar riwayat anggaran harian beserta rincian pengeluaran per tanggal dari gabungan `daily_budgets` dan `daily_expenses` (status Hemat / Pas / Overbudget, fitur filter tanggal & hapus catatan salah input).
  - Validasi rentang filter tanggal, state loading saat query rekap SQLite, empty state informatif ketika belum ada riwayat pengeluaran tersimpan, dan pesan error bila pembacaan lokal gagal.

---

### Anggota 3 — Modul `lib/features/warung_catalog/` (`US-03`)

#### `TASK-07` — Screen 7: Beranda & Eksplorasi Warung
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_home_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan katalog publik warung murah Singaraja yang **hanya berstatus `APPROVED`**, pencarian nama/patokan kos, chip pintas *Smart Budget Matcher*, serta badge jelas **Halal / Non-Halal** dan kisaran harga pada setiap kartu warung.
  - Validasi kata kunci pencarian, indikator loading saat mengambil data Supabase, empty state bila belum ada warung terverifikasi atau pencarian tidak ditemukan, serta pesan error + tombol *Coba Lagi* saat koneksi gagal.

#### `TASK-08` — Screen 8: Filter Ketat Berlapis
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_filter_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Layar penyaringan berlapis mencakup: Status **Halal / Non-Halal**, **Rentang Harga** (`price_min` – `price_max` / batas porsi), **4 Kategori** (`Makanan Berat`, `Lauk/Lalapan`, `Mie/Kuah`, `Minuman/Jajanan`), dan **5 Jenis** (`Ayam`, `Ikan`, `Babi`, `Tahu/Tempe`, `Sayur`) beserta pratinjau jumlah hasil.
  - Validasi batas harga minimum `<=` maksimum, state loading saat menerapkan query filter, empty state jelas bila kombinasi filter terlalu ketat (dengan tombol *Reset Filter*), dan penanganan pesan error jaringan.

#### `TASK-09` — Screen 9: Detail Warung, Menu & Rata-rata Rating
- **Lapisan File:**
  - `lib/features/warung_catalog/screens/warung_detail_screen.dart`
  - `lib/features/warung_catalog/providers/warung_catalog_provider.dart`
  - `lib/features/warung_catalog/data/warung_catalog_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan informasi lengkap warung `APPROVED`: foto warung, badge Halal/Non-Halal, patokan alamat kos/gang & koordinat GPS, daftar menu dari tabel `warung_menus`, rata-rata skor rasa `1–10` beserta label otomatis & ringkasan porsi dari `reviews`, serta navigasi ke daftar/tulis ulasan.
  - Validasi parameter `warungId`, state loading saat memuat detail + menu + ringkasan rating, empty state pada seksi menu atau ulasan bila belum tersedia, serta pesan error ramah pengguna bila data gagal dimuat.

---

### Anggota 4 — Modul `lib/features/warung_submit/` (`US-04`)

#### `TASK-10` — Screen 10: Form Tambah Warung & Foto Kamera
- **Lapisan File:**
  - `lib/features/warung_submit/screens/warung_form_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form input nama warung, status Halal/Non-Halal, rentang harga (`price_min`, `price_max`), daftar menu awal (`warung_menus` dengan kategori & jenis bahan), serta pengambilan foto warung/menu melalui kamera atau galeri (`image_picker`).
  - Validasi ketat: wajib nama & harga valid (`price_min <= price_max`), minimal 1 item menu/kategori, **otomatis mengunci `NON_HALAL` bila jenis memuat `Babi`**, state loading saat memproses gambar/submit, empty state pratinjau foto & daftar menu sebelum diisi, serta pesan error bila kamera/unggah foto gagal.

#### `TASK-11` — Screen 11: Pemilih Titik GPS & Patokan Alamat Kos
- **Lapisan File:**
  - `lib/features/warung_submit/screens/location_picker_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Layar pengambilan koordinat lokasi warung menggunakan `geolocator` (`latitude`, `longitude`) yang dipadukan dengan input wajib **Patokan Alamat Kos / Gang** (`address_landmark`).
  - **Aturan Edge-Case Wajib:** Jika GPS mati atau izin lokasi ditolak, tampilkan status informatif/error ringan tanpa memblokir pengiriman, namun **validasi tetap mewajibkan patokan alamat kos/gang diisi secara manual**; dilengkapi indikator loading saat mencari sinyal GPS dan empty state ketika titik koordinat belum diambil.

#### `TASK-12` — Screen 12: Draft Warung Offline (SQLite) & Status Pengajuan
- **Lapisan File:**
  - `lib/features/warung_submit/screens/warung_draft_status_screen.dart`
  - `lib/features/warung_submit/providers/warung_submit_provider.dart`
  - `lib/features/warung_submit/data/warung_submit_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan dua bagian terpadu bagi pengaju: (1) daftar draft lokal dari tabel SQLite `offline_warung_drafts` saat sinyal mati beserta tombol **Kirim/Sinkronkan ke Supabase** dan hapus draft, serta (2) daftar riwayat pengajuan milik pengguna sendiri di Supabase (`PENDING`, `APPROVED`, `REJECTED` beserta `curator_note`).
  - Validasi kelengkapan draft sebelum sinkronisasi, state loading selama unggah draft ke Supabase (`PENDING`), empty state ketika tidak ada draft offline maupun riwayat pengajuan, dan pesan error jelas apabila sinkronisasi gagal karena masih offline.

---

### Anggota 5 — Modul `lib/features/review_curator/` (`US-05`)

#### `TASK-13` — Screen 13: Form Tulis Review Anak Kos (Skor 1-10 & Ukuran Porsi)
- **Lapisan File:**
  - `lib/features/review_curator/screens/write_review_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Form ulasan warung dengan pemilih **Skor `1–10`** yang langsung menampilkan **Label Otomatis** (`9–10 Enak`, `6–8 Lumayan`, `3–5 Kurang Enak`, `1–2 Busuk`), pemilih **Ukuran Porsi** (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`), serta komentar pengalaman makan.
  - **Aturan `UNIQUE(warung_id, user_id)`:** Mengecek apakah mahasiswa sudah pernah mengulas warung tersebut (mode perbarui ulasan atau tolak duplikasi dengan pesan ramah), validasi skor/porsi/komentar, state loading saat mengirim ke Supabase, empty/initial state bila belum pernah mengulas, dan penanganan pesan error RLS/jaringan.

#### `TASK-14` — Screen 14: Daftar Ulasan Warung
- **Lapisan File:**
  - `lib/features/review_curator/screens/warung_reviews_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Menampilkan seluruh ulasan anak kos pada suatu warung beserta distribusi skor `1–10`, badge label rasa (`Enak` s.d. `Busuk`), badge ukuran porsi (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`), filter pengurutan ulasan, serta aksi edit/hapus khusus pada ulasan milik pengguna sendiri.
  - Validasi filter ulasan, state loading saat memuat daftar ulasan dari Supabase, empty state informatif ("Belum ada ulasan anak kos untuk warung ini"), serta pesan error apabila gagal memuat data.

#### `TASK-15` — Screen 15: Dashboard Moderasi Kurator (RLS)
- **Lapisan File:**
  - `lib/features/review_curator/screens/curator_moderation_screen.dart`
  - `lib/features/review_curator/providers/review_curator_provider.dart`
  - `lib/features/review_curator/data/review_curator_repository.dart`
- **Cakupan Fitur & Standar State:**
  - Dashboard khusus akun berperan `KURATOR` (dilindungi Supabase RLS) untuk meninjau antrean warung baru berstatus `PENDING`, memeriksa foto, daftar menu, patokan alamat kos, **memverifikasi kebenaran status Halal/Non-Halal**, memeriksa kewajaran harga, lalu mengeksekusi **Approve (`APPROVED`)** atau **Reject (`REJECTED`)** beserta catatan kurator (`curator_note`).
  - Validasi catatan kurator (wajib diisi saat menolak pengajuan) & konsistensi label Halal, indikator loading saat memproses keputusan moderasi, empty state ketika seluruh antrean `PENDING` sudah selesai diverifikasi, serta pesan error jelas jika pengguna non-kurator ditolak oleh Supabase RLS atau koneksi terputus.
