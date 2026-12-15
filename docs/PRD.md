# Product Requirements Document (PRD) — Warung Kere Hore

- **Nama Aplikasi:** Warung Kere Hore (`warung_kere_hore`)
- **Konteks Proyek:** UAS Pemrograman Mobile (Tim 5 Anggota)
- **Wilayah Sasaran:** Kawasan Kos Mahasiswa di Singaraja, Bali (Kampus Tengah, Jinengdalem, Banyuasri, Kampung Baru, dan sekitarnya)
- **Teknologi Utama:** Flutter, Provider (`ChangeNotifier`), Supabase (Auth, PostgreSQL + RLS, Storage), SQLite Lokal (`sqflite`), Geolocator, Image Picker, Intl

---

## 1. Masalah Nyata Anak Kos di Singaraja

Mahasiswa perantau (anak kos) di Singaraja menghadapi permasalahan harian yang spesifik terkait makan sehari-hari:
1. **Krisis Saldo Makan Tengah/Akhir Bulan:** Banyak anak kos memiliki jatah harian ketat (misalnya Rp20.000–Rp25.000/hari untuk 2–3 kali makan), tetapi tidak memiliki alat bantu praktis yang langsung menghubungkan sisa uang harian dengan daftar warung/menu yang benar-benar terbeli.
2. **Kebutuhan Kepastian Status Halal vs Non-Halal:** Di Singaraja, warung makan rumahan dengan menu *Halal* dan *Non-Halal* (seperti olahan Babi) sering berada berdampingan di gang yang sama tanpa papan keterangan jelas. Mahasiswa sangat membutuhkan filter dan verifikasi **Halal / Non-Halal** yang dapat dipercaya.
3. **Ketidakpastian Harga, Rasa, & Ukuran Porsi:** Rating bintang 1–5 konvensional sering tidak menggambarkan realitas anak kos—apakah rasanya benar-benar layak atau justru tidak segar, serta apakah porsinya mengenyangkan (*Porsi Kuli/Banyak*) atau *Sedikit*.
4. **Lokasi Warung Masuk Gang & Sinyal Tidak Stabil:** Banyak warung murah tersembunyi di gang kos yang sulit dilacak hanya lewat peta umum (lebih mudah ditemukan lewat patokan kos/gang), ditambah sinyal internet di dalam kamar kos atau gang sempit sering putus-nyambung saat mahasiswa ingin mencatat pengeluaran atau menyimpan temuan warung baru.

---

## 2. Pengguna Sasaran (Target Users)

Aplikasi dirancang untuk **dua peran pengguna** yang diatur dalam tabel `profiles` dan dikunci menggunakan **Supabase Row Level Security (RLS)**:

### 2.1. Mahasiswa (`MAHASISWA`)
- Mahasiswa / penghuni kos di Singaraja yang membutuhkan rekomendasi warung sesuai sisa anggaran makan harian dan preferensi kehalalan.
- **Aktivitas utama:** Mengatur lokasi kos & profil, menghitung batas makan harian (*Smart Budget Matcher*), mencatat pengeluaran makan harian di SQLite, mencari warung dengan filter berlapis, mengajukan warung murah baru (online maupun *draft* offline), serta menulis maksimal **1 ulasan jujur per warung**.

### 2.2. Kurator (`KURATOR`)
- Verifikator komunitas yang bertugas menjaga kualitas dan keamanan data warung sebelum tampil ke publik.
- **Aktivitas utama:** Mengakses Dashboard Moderasi Kurator (dilindungi Supabase RLS) untuk memeriksa pengajuan warung berstatus `PENDING`, memvalidasi kebenaran label **Halal/Non-Halal** (terutama memastikan warung berlauk Babi tidak salah dilabeli Halal), menilai kewajaran harga dan patokan alamat kos, lalu menyetujui (`APPROVED`) atau menolak (`REJECTED`) pengajuan.

---

## 3. Rincian Fitur Utama & Aturan Bisnis

### 3.1. Smart Budget Matcher & Pencatat Pengeluaran Offline (SQLite)
- Pengguna menginput **Saldo Makan Harian** dan **Target Frekuensi Makan** (contoh: saldo `Rp20.000` untuk `2x` makan menghasilkan batas awal `Rp10.000 / porsi`).
- Sistem menyaring warung dan menu di katalog yang harga termurahnya masuk ke dalam batas porsi (`price_min <= batas_per_porsi`).
- Setiap kali pengguna selesai makan, pengeluaran dicatat ke tabel lokal `daily_expenses` di SQLite dan dikaitkan ke `daily_budgets` hari tersebut.
- Batas rekomendasi makan berikutnya dihitung ulang secara dinamis dari sisa saldo dibagi sisa target makan harian:
  $$\text{Batas Harga per Porsi} = \left\lfloor \frac{\text{Sisa Saldo Harian}}{\max(\text{Sisa Target Makan}, 1)} \right\rfloor$$
- Jika total pengeluaran melampaui saldo harian (*overbudget*), sistem tetap menyimpan catatan pengeluaran di SQLite disertai peringatan defisit agar rekap keuangan harian tetap akurat.

### 3.2. Filter Ketat Berlapis (Halal/Non-Halal, Harga, Kategori, & Jenis)
- Katalog publik **hanya menampilkan warung dengan status `APPROVED`**. Warung berstatus `PENDING` atau `REJECTED` disembunyikan sepenuhnya melalui kebijakan Supabase RLS.
- Pengguna dapat menyaring katalog warung dan menu secara berlapis berdasarkan:
  1. **Status Kehalalan:** `Halal` atau `Non-Halal` (serta opsi Semua).
  2. **Rentang Harga:** Batas harga minimum–maksimum atau sinkron otomatis dengan batas porsi *Smart Budget Matcher*.
  3. **Kategori Menu:** `Makanan Berat`, `Lauk/Lalapan`, `Mie/Kuah`, `Minuman/Jajanan`.
  4. **Jenis Bahan Utama:** `Ayam`, `Ikan`, `Babi`, `Tahu/Tempe`, `Sayur`.
- **Aturan Konsistensi Halal:** Apabila suatu warung atau menu memiliki jenis bahan `Babi`, sistem wajib mengunci status warung menjadi `Non-Halal`.

### 3.3. Skala Rating 1–10 & Ukuran Porsi Spesifik Anak Kos
- Setiap ulasan mahasiswa menggunakan **Skor Rasa `1–10`** yang otomatis menghasilkan label kualitas rasa tanpa bisa dimanipulasi manual:

| Rentang Skor | Label Rasa Otomatis | Makna bagi Anak Kos |
| :---: | :--- | :--- |
| **9 – 10** | **Enak** | Sangat direkomendasikan, rasa juara untuk harga anak kos |
| **6 – 8** | **Lumayan** | Layak dan aman untuk makan harian |
| **3 – 5** | **Kurang Enak** | Rasa kurang cocok / di bawah standar |
| **1 – 2** | **Busuk** | Tidak layak konsumsi / basi / sangat mengecewakan |

- Setiap ulasan juga wajib memilih **Ukuran Porsi**:
  - `Porsi Kuli/Banyak`
  - `Pas`
  - `Sedikit`
- **Aturan Anti-Spam (`UNIQUE(warung_id, user_id)`):** Satu akun mahasiswa **maksimal hanya dapat memberikan 1 ulasan per warung** (pengguna dapat memperbarui ulasannya jika sudah pernah mengulas warung tersebut).

### 3.4. Pengajuan Warung Baru, Fallback Lokasi Manual, & Offline Draft SQLite
- Mahasiswa dapat mengajukan warung baru lengkap dengan nama warung, status Halal/Non-Halal, rentang harga & menu, foto kamera/galeri (`image_picker`), titik koordinat GPS (`geolocator`), dan **patokan alamat kos/gang**.
- **Aturan Fallback GPS:** Jika GPS perangkat mati atau izin lokasi ditolak pengguna, pengajuan tetap dapat dilanjutkan (`latitude` dan `longitude` bernilai `null`), namun pengguna **tetap wajib mengisi patokan alamat kos/gang secara manual** (contoh: *"Gang depan Kos Putri Ayu, 50m dari Kampus Tengah"*).
- **Mode Offline (`offline_warung_drafts`):** Saat sinyal internet mati, data pengajuan beserta path foto lokal disimpan sebagai draft di SQLite lokal dan dapat disinkronkan ke Supabase (sebagai `PENDING`) ketika perangkat kembali online.

---

## 4. User Stories (`US-01` s.d. `US-05`) & Kriteria Keberhasilan

### US-01 — Autentikasi, Lokasi Kos, & Profil Peran (`auth_profile`)
> **Sebagai** mahasiswa atau kurator di Singaraja, **saya ingin** mendaftar akun dengan mencantumkan lokasi kos serta masuk sesuai peran saya, **sehingga** aplikasi dapat menyimpan identitas ulasan, pengajuan warung, dan hak akses moderasi saya secara aman.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Pengguna dapat registrasi (nama, email, password, lokasi kos, dan peran) serta login/logout melalui Supabase Auth.
- Data profil tersimpan di tabel `profiles` dan peran pengguna (`MAHASISWA` / `KURATOR`) terbaca dengan benar untuk mengatur akses layar moderasi.
- Halaman Profil menampilkan informasi pengguna aktif serta informasi **About 5 NIM** anggota tim pengembang.

### US-02 — Perencanaan & Pencatatan Saldo Makan Harian Offline (`budget_tracker`)
> **Sebagai** mahasiswa kos dengan uang saku terbatas, **saya ingin** menghitung batas harga sekali makan dari saldo harian saya dan mencatat setiap pengeluaran makan tanpa bergantung pada internet, **sehingga** uang makan saya cukup hingga target makan harian terpenuhi.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Input saldo harian (mis. `Rp20.000`) dan target frekuensi makan (mis. `2x`) menghasilkan rekomendasi batas porsi (`Rp10.000/porsi`) secara akurat dan menyaring rekomendasi warung yang sesuai.
- Seluruh target anggaran (`daily_budgets`) dan catatan makan (`daily_expenses`) tersimpan dan terbaca 100% secara offline melalui SQLite lokal.
- Riwayat dan rekap harian menampilkan total terpakai, sisa saldo, sisa jatah makan, serta indikator peringatan apabila *overbudget*.

### US-03 — Pencarian Warung Murah dengan Filter Ketat Berlapis (`warung_catalog`)
> **Sebagai** mahasiswa pencari makan di Singaraja, **saya ingin** menelusuri daftar warung terverifikasi dan menyaringnya berdasarkan status Halal/Non-Halal, harga, kategori menu, serta jenis lauk, **sehingga** saya cepat menemukan makanan yang aman, cocok, dan sesuai isi dompet.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Beranda dan hasil pencarian **hanya** menampilkan warung dengan status `APPROVED` (warung `PENDING` / `REJECTED` tidak pernah muncul di katalog publik).
- Kombinasi filter Halal/Non-Halal, Rentang Harga, 4 Kategori Menu, dan 5 Jenis Bahan Utama bekerja secara akurat serta menampilkan *Empty State* informatif bila tidak ada warung yang cocok.
- Halaman Detail Warung menampilkan foto, label Halal/Non-Halal, patokan alamat kos/gang, daftar `warung_menus`, rata-rata skor 1–10 beserta labelnya, dan ringkasan ukuran porsi.

### US-04 — Pengajuan Warung Baru, Patokan Kos, & Draft Offline (`warung_submit`)
> **Sebagai** mahasiswa yang menemukan warung murah di sekitar kos, **saya ingin** mendaftarkan warung tersebut beserta foto dan titik lokasi (atau menyimpannya sebagai draft saat sinyal mati), **sehingga** teman kos lain dapat ikut terbantu setelah warung diverifikasi Kurator.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Pengajuan online mengunggah foto ke Supabase Storage dan menyimpan data warung ke tabel `warungs` dengan status awal wajib `PENDING`.
- Saat GPS mati atau izin lokasi ditolak, pengguna tidak gagal submit selama **patokan alamat kos/gang diisi secara manual** (validasi menolak form jika patokan alamat kosong).
- Pemilihan jenis bahan `Babi` otomatis mengunci status warung menjadi `Non-Halal`.
- Saat koneksi internet terputus, data tersimpan ke tabel SQLite `offline_warung_drafts` dan dapat dikirim ke Supabase ketika kembali online.

### US-05 — Ulasan Anak Kos (Skor 1–10 & Porsi) & Moderasi Kurator (`review_curator`)
> **Sebagai** mahasiswa saya ingin memberi skor rasa 1–10 dan ukuran porsi yang jujur, dan **sebagai** kurator saya ingin memverifikasi label Halal/Non-Halal serta kewajaran harga warung baru, **sehingga** komunitas anak kos mendapatkan informasi yang akurat dan bebas spam.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Input skor `1–10` otomatis menetapkan label `Enak` (9–10), `Lumayan` (6–8), `Kurang Enak` (3–5), atau `Busuk` (1–2), disertai pilihan porsi (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`).
- Constraint `UNIQUE(warung_id, user_id)` mencegah 1 akun mahasiswa mengirim lebih dari 1 ulasan pada warung yang sama (percobaan ulasan ganda diarahkan ke pembaruan ulasan atau menampilkan pesan jelas).
- Hanya akun dengan peran `KURATOR` (melalui kebijakan Supabase RLS) yang dapat membuka antrean `PENDING` dan mengubah status warung menjadi `APPROVED` atau `REJECTED`.

---

## 5. Indikator Keberhasilan Proyek (Project Success Criteria)

1. **Kepatuhan Arsitektur 100%:** Seluruh 15 screen aktif mematuhi pola `Screen -> Provider -> Repository` tanpa satu pun pemanggilan langsung Supabase atau SQLite di file `*_screen.dart`.
2. **Ketahanan State UI:** Seluruh 15 screen aktif memiliki validasi input, indikator *loading*, tampilan *empty state*, dan penanganan pesan *error* yang ramah pengguna.
3. **Keamanan Data & RLS:** Kredensial Supabase hanya dibaca dari `--dart-define` (`SUPABASE_URL` dan `SUPABASE_ANON_KEY`), serta aturan moderasi 2 peran dan batas 1 ulasan per warung terkunci di level database.
4. **Keandalan Mode Offline:** Fitur pencatat saldo makan harian dan penyimpanan draft pengajuan warung tetap berjalan lancar saat perangkat berada dalam mode pesawat (*airplane mode*).
