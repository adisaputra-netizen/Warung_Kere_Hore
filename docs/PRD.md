# Product Requirements Document (PRD) — Warung Kere Hore

- **Nama Aplikasi:** Warung Kere Hore (`warung_kere_hore`)
- **Konteks Proyek:** UAS Pengembangan Aplikasi Mobile Undiksha (Tim 5 Anggota — 15 Screen Aktif)
- **Wilayah Sasaran:** Kawasan Kos & Perantau di Singaraja, Bali (Banyuning, Penarukan, Kampung Baru, Jinengdalem, Kampus Tengah, dan sekitarnya)
- **Teknologi Utama:** Flutter, Provider (`ChangeNotifier`), Supabase (Auth, PostgreSQL + RLS, Storage), SQLite Lokal (`sqflite`), Geolocator, Image Picker, Intl

---

## 1. Masalah Nyata Anak Kos di Singaraja

Anak kos dan perantau (penghuni kos umum, baik pelajar/mahasiswa, pekerja muda, maupun perantau lainnya) di Singaraja menghadapi permasalahan harian yang spesifik terkait makan sehari-hari:
1. **Krisis Saldo Makan Tengah/Akhir Bulan:** Banyak anak kos memiliki jatah harian ketat (misalnya Rp20.000–Rp25.000/hari untuk 2–3 kali makan), tetapi tidak memiliki alat bantu praktis yang langsung menghubungkan sisa uang harian dengan daftar warung/menu yang benar-benar terbeli.
2. **Kebutuhan Kepastian Status Halal vs Non-Halal:** Di Singaraja, warung makan rumahan dengan menu *Halal* dan *Non-Halal* (seperti olahan Babi) sering berada berdampingan di gang yang sama tanpa papan keterangan jelas. Anak kos sangat membutuhkan filter dan verifikasi **Halal / Non-Halal** yang dapat dipercaya.
3. **Ketidakpastian Harga, Rasa, & Ukuran Porsi:** Rating bintang 1–5 konvensional sering tidak menggambarkan realitas anak kos—apakah rasanya benar-benar layak atau justru tidak segar, serta apakah porsinya mengenyangkan (*Porsi Kuli/Banyak*) atau *Sedikit*.
4. **Lokasi Warung Masuk Gang & Sinyal Tidak Stabil:** Banyak warung murah tersembunyi di gang kos yang sulit dilacak hanya lewat peta umum (lebih mudah ditemukan lewat patokan kos/gang), ditambah sinyal internet di dalam kamar kos atau gang sempit sering putus-nyambung saat penghuni kos ingin mencatat pengeluaran atau menyimpan temuan warung baru.

---

## 2. Pengguna Sasaran (Target Users)

Aplikasi dirancang untuk **dua peran pengguna** yang diatur dalam tabel `profiles` dan dikunci menggunakan **Supabase Row Level Security (RLS)**:

### 2.1. Anak Kos / Penghuni Kos (`ngekos`)
- Seluruh anak kos, penghuni kos, atau perantau di Singaraja (tidak dibatasi khusus mahasiswa ber-NIM) yang membutuhkan rekomendasi warung sesuai sisa anggaran makan harian dan preferensi kehalalan.
- Pendaftaran akun pengguna **tidak mensyaratkan input `NIM`** (cukup Nama Lengkap, Email, Password, Lokasi Tempat Tinggal/Kos, dan Peran).
- **Aktivitas utama:** Mengatur lokasi kos & profil, menghitung batas makan harian (*Smart Budget Matcher*), mencatat pengeluaran makan harian secara offline di SQLite, mencari warung dengan filter berlapis, mengajukan warung murah baru (online maupun *draft* offline), serta menulis maksimal **1 ulasan jujur per warung**.

### 2.2. Kurator (`KURATOR` / `kurator`)
- Verifikator komunitas yang bertugas menjaga kualitas dan keamanan data warung sebelum tampil ke publik.
- **Aktivitas utama:** Mengakses Dashboard Moderasi Kurator (dilindungi Supabase RLS) untuk memeriksa pengajuan warung berstatus `PENDING`, memvalidasi kebenaran label **Halal/Non-Halal** (terutama memastikan warung berlauk Babi tidak salah dilabeli Halal), menilai kewajaran harga dan patokan alamat kos, lalu menyetujui (`APPROVED`) atau menolak (`REJECTED`) pengajuan beserta catatan kurator.
- **Catatan Kebijakan Registrasi (Simulasi UAS):** Opsi pemilihan peran `ngekos` (Anak Kos) / `kurator` (`KURATOR`) pada halaman Register disediakan secara sadar untuk memudahkan simulasi dan verifikasi dua akun saat demo UAS. Setelah akun terdaftar, kolom `role` pada tabel `profiles` **dikunci di level database (RLS)** sehingga akun `ngekos` tidak dapat menaikkan hak aksesnya sendiri menjadi `kurator`.

---

## 3. Rincian Fitur Utama & Aturan Bisnis

### 3.1. Smart Budget Matcher & Pencatat Pengeluaran Offline (SQLite)
- Pengguna (`ngekos`) menginput **Saldo Makan Harian** (`total_budget`) dan **Target Frekuensi Makan** (`meal_target`), contoh: saldo `Rp20.000` untuk `2x` makan menghasilkan batas awal `Rp10.000 / porsi`. Jika pengguna mengubah anggaran di tengah hari pada tanggal yang sama, data diperbarui (*upsert*) berdasarkan `(user_id, budget_date)`.
- Sistem menyaring warung dan menu di katalog yang harga termurahnya masuk ke dalam batas porsi (`price_min <= batas_per_porsi`).
- Setiap kali pengguna selesai makan, pengeluaran dicatat ke tabel lokal `daily_expenses` di SQLite dan dikaitkan ke `daily_budgets` hari tersebut (terisolasi per `user_id` agar aman saat pengujian 2 akun di 1 perangkat).
- **Aturan Sesi Makan vs Jajan:** Transaksi dengan sesi makan utama (`Sarapan`, `Makan Siang`, `Makan Malam`) mengurangi **Sisa Saldo Harian** sekaligus mengurangi **Sisa Target Makan** (1 transaksi = 1 porsi makan). Transaksi dengan sesi `Jajan` **hanya mengurangi Sisa Saldo Harian** tanpa mengurangi Sisa Target Makan utama.
- Batas rekomendasi makan berikutnya dihitung ulang secara dinamis:
  $$\text{Batas Harga per Porsi} = \left\lfloor \frac{\max(\text{Sisa Saldo Harian}, 0)}{\max(\text{Sisa Target Makan}, 1)} \right\rfloor$$
- Jika total pengeluaran melampaui saldo harian (*overbudget*), sistem tetap menyimpan catatan pengeluaran di SQLite disertai peringatan defisit (`Sisa Saldo < 0`, batas rekomendasi `Rp0`) agar rekap keuangan harian tetap akurat.

### 3.2. Filter Ketat Berlapis (Halal/Non-Halal, Harga, Kategori, & Jenis)
- Katalog publik **hanya menampilkan warung dengan status `APPROVED`**. Warung berstatus `PENDING` atau `REJECTED` disembunyikan sepenuhnya melalui kebijakan Supabase RLS.
- Anak kos / penghuni kos dapat menyaring katalog warung dan menu secara berlapis berdasarkan:
  1. **Status Kehalalan:** `Halal`, `Non-Halal`, atau `Semua`.
  2. **Rentang Harga:** Batas harga minimum–maksimum atau sinkron otomatis dengan batas porsi *Smart Budget Matcher*.
  3. **Kategori Menu:** `Makanan Berat`, `Lauk/Lalapan`, `Mie/Kuah`, `Minuman/Jajanan`.
  4. **Jenis Bahan Utama:** `Ayam`, `Ikan`, `Babi`, `Tahu/Tempe`, `Sayur`.
- **Aturan Konsistensi Halal & Harga:**
  - Apabila suatu warung memiliki minimal satu menu dengan jenis bahan `Babi`, sistem wajib mengunci status warung menjadi `NON_HALAL` (baik saat pengajuan maupun moderasi).
  - Rentang `price_min` dan `price_max` warung disinkronkan dari harga terendah dan tertinggi pada daftar `warung_menus` agar rekomendasi *Smart Budget Matcher* selalu konsisten dengan harga menu aslinya.

### 3.3. Skala Rating 1–10 & Ukuran Porsi Spesifik Anak Kos
- Setiap ulasan anak kos (`ngekos`) menggunakan **Skor Rasa `1–10`** yang otomatis menghasilkan label kualitas rasa tanpa bisa dimanipulasi manual (dikunci di aplikasi dan constraint database):

| Rentang Skor | Label Rasa Otomatis | Makna bagi Anak Kos |
| :---: | :--- | :--- |
| **9 – 10** | **Enak** | Sangat direkomendasikan, rasa juara untuk harga anak kos |
| **6 – 8** | **Lumayan** | Layak dan aman untuk makan harian |
| **3 – 5** | **Kurang Enak** | Rasa kurang cocok / di bawah standar |
| **1 – 2** | **Busuk** | Tidak layak konsumsi / basi / sangat mengecewakan |

- Setiap ulasan juga wajib memilih **Ukuran Porsi**: `Porsi Kuli/Banyak`, `Pas`, atau `Sedikit`.
- **Aturan Anti-Spam (`UNIQUE(warung_id, user_id)`):** Satu akun pengguna (`ngekos`) **maksimal hanya dapat memberikan 1 ulasan per warung** (percobaan mengulas ulang diarahkan ke mode pembaruan ulasan milik sendiri).

### 3.4. Pengajuan Warung Baru, Fallback Lokasi Manual, Offline Draft, & Alur Penolakan
- Anak kos / penghuni kos (`ngekos`) dapat mengajukan warung baru lengkap dengan nama warung, status Halal/Non-Halal, daftar menu awal (`warung_menus`), foto kamera/galeri (`image_picker`), koordinat GPS (`geolocator`), dan **patokan alamat kos/gang**.
- **Aturan Fallback GPS:** Jika GPS perangkat mati atau izin lokasi ditolak pengguna, pengajuan tetap dapat dilanjutkan (`latitude` dan `longitude` bernilai `null`), namun pengguna **tetap wajib mengisi patokan alamat kos/gang secara manual** (contoh: *"Gang depan Kos Putri Ayu, 50m dari Kampus Tengah"*).
- **Mode Offline (`offline_warung_drafts`):** Saat sinyal internet mati, data pengajuan beserta path foto lokal disimpan sebagai draft di SQLite lokal dan dapat disinkronkan ke Supabase (sebagai `PENDING`) ketika perangkat kembali online.
- **Alur Warung `REJECTED`:** Jika Kurator menolak pengajuan dengan alasan (`curator_note`), pengaju melihat status `REJECTED` dan catatan perbaikannya di Screen 12. Pengaju tidak dapat mengubah status warung secara langsung (diblokir RLS), melainkan dapat menekan aksi **Ajukan Ulang** untuk menyalin data ke form pengajuan baru sebagai record `PENDING` baru.

---

## 4. User Stories (`US-01` s.d. `US-05`) & Kriteria Keberhasilan

### US-01 — Autentikasi, Lokasi Kos, & Profil Peran (`auth_profile`)
> **Sebagai** anak kos / penghuni kos (`ngekos`) atau kurator (`kurator`) di Singaraja, **saya ingin** mendaftar akun tanpa syarat NIM dengan mencantumkan lokasi kos serta masuk sesuai peran saya, **agar** aplikasi dapat menyimpan identitas ulasan, pengajuan warung, dan hak akses moderasi saya secara aman.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Pengguna dapat registrasi cukup dengan nama lengkap, email, password, lokasi tempat tinggal/kos, dan peran (`ngekos` atau `kurator` — tanpa wajib input `NIM`) serta login/logout melalui Supabase Auth.
- Data profil tersimpan di tabel `profiles`, peran (`ngekos` / `kurator`) terbaca akurat, dan kolom `role` terkunci dari perubahan sepihak melalui RLS.
- Halaman Profil menampilkan data pengguna aktif (menyembunyikan baris NIM jika kosong atau `'-'`) serta tetap mencantumkan informasi **About Tim Pengembang (5 Nama, 5 NIM Mahasiswa Undiksha, dan pembagian 3 screen masing-masing anggota)**.

### US-02 — Perencanaan & Pencatatan Saldo Makan Harian Offline (`budget_tracker`)
> **Sebagai** anak kos / penghuni kos (`ngekos`) dengan anggaran makan harian terbatas, **saya ingin** menghitung batas harga sekali makan dari saldo harian dan mencatat setiap pengeluaran makan tanpa bergantung pada internet, **agar** uang makan saya cukup hingga target makan harian terpenuhi.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Input saldo harian (mis. `Rp20.000`) dan target frekuensi makan (mis. `2x`) menghasilkan batas porsi (`Rp10.000/porsi`) yang akurat dan dapat dipakai menyaring katalog warung.
- Seluruh target anggaran (`daily_budgets`) dan catatan makan (`daily_expenses`) berjalan 100% offline melalui SQLite lokal serta terisolasi per `user_id`.
- Riwayat harian menampilkan total terpakai, sisa saldo, sisa jatah makan (membedakan sesi makan utama vs `Jajan`), serta peringatan jelas saat *overbudget*.

### US-03 — Pencarian Warung Murah dengan Filter Ketat Berlapis (`warung_catalog`)
> **Sebagai** anak kos / penghuni kos (`ngekos`) pencari makan di Singaraja, **saya ingin** menelusuri daftar warung terverifikasi dan menyaringnya berdasarkan status Halal/Non-Halal, harga, kategori menu, serta jenis lauk, **agar** saya cepat menemukan makanan yang aman, cocok, dan sesuai isi dompet.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Beranda dan hasil pencarian **hanya** menampilkan warung berstatus `APPROVED` (warung `PENDING` / `REJECTED` tidak pernah muncul di katalog publik).
- Kombinasi filter Halal/Non-Halal, Rentang Harga, 4 Kategori Menu, dan 5 Jenis Bahan Utama bekerja akurat serta menampilkan *Empty State* dengan opsi *Reset Filter* bila hasil kosong.
- Halaman Detail Warung menampilkan foto, badge Halal/Non-Halal, patokan alamat kos/gang, daftar `warung_menus`, rata-rata skor 1–10 beserta label otomatisnya, dan ringkasan ukuran porsi.

### US-04 — Pengajuan Warung Baru, Patokan Kos, & Draft Offline (`warung_submit`)
> **Sebagai** anak kos / penghuni kos (`ngekos`) yang menemukan warung murah di sekitar kos, **saya ingin** mendaftarkan warung tersebut beserta foto dan titik lokasi (atau menyimpannya sebagai draft saat sinyal mati), **agar** penghuni kos lain dapat ikut terbantu setelah warung diverifikasi Kurator.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Pengajuan online mengompres dan mengunggah foto ke Supabase Storage lalu menyimpan data ke `warungs` dengan status awal wajib `PENDING` beserta `warung_menus`.
- Saat GPS mati atau izin lokasi ditolak, form tetap dapat dikirim selama **patokan alamat kos/gang diisi manual** (validasi menolak jika kosong/spasi saja).
- Pemilihan jenis bahan `Babi` otomatis mengunci status warung menjadi `NON_HALAL`.
- Saat koneksi terputus, data tersimpan ke SQLite `offline_warung_drafts` dan dapat disinkronkan ke Supabase ketika kembali online.

### US-05 — Ulasan Anak Kos (Skor 1–10 & Porsi) & Moderasi Kurator (`review_curator`)
> **Sebagai** anak kos / penghuni kos (`ngekos`) saya ingin memberi skor rasa 1–10 dan ukuran porsi yang jujur, dan **sebagai** kurator (`KURATOR` / `kurator`) saya ingin memverifikasi label Halal/Non-Halal serta kewajaran harga warung baru, **agar** komunitas anak kos mendapatkan informasi yang akurat dan bebas spam.

**Kriteria Keberhasilan (Acceptance Criteria):**
- Input skor `1–10` otomatis menetapkan label `Enak` (9–10), `Lumayan` (6–8), `Kurang Enak` (3–5), atau `Busuk` (1–2), disertai pilihan porsi (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`).
- Constraint `UNIQUE(warung_id, user_id)` mencegah 1 akun mengirim lebih dari 1 ulasan pada warung yang sama (diarahkan ke pembaruan ulasan milik sendiri).
- Hanya akun `KURATOR` (`kurator`, dikunci Supabase RLS) yang dapat mengakses antrean `PENDING` dan mengubah status warung menjadi `APPROVED` atau `REJECTED` dengan `curator_note`.

---

## 5. Kebutuhan Non-Fungsional (NFR) & Batasan Ruang Lingkup (*Out of Scope*)

### Kebutuhan Non-Fungsional
1. **Kepatuhan Arsitektur 100%:** Seluruh 15 screen aktif mematuhi pola `Screen -> Provider -> Repository` tanpa pemanggilan langsung Supabase atau SQLite di `*_screen.dart`.
2. **Ketahanan State UI:** Seluruh 15 screen aktif memiliki validasi input, state *loading*, *empty state*, dan pesan *error* ramah pengguna dalam Bahasa Indonesia.
3. **Optimasi Media & Format:** Foto dari kamera/galeri dikompres sebelum diunggah (`maxWidth: 1080`, `imageQuality: 75`, target `< 2 MB`), serta seluruh nominal mata uang diformat seragam menggunakan paket `intl` (`Rp10.000`).
4. **Keamanan & Mode Offline:** Kredensial Supabase hanya dibaca lewat `--dart-define`, hak akses terkunci oleh RLS di level database, dan fitur budget tracker + draft warung berjalan lancar pada mode pesawat (*airplane mode*).

### Batasan Ruang Lingkup (*Out of Scope*)
- Tidak mencakup transaksi pemesanan/pembayaran makanan online maupun pengiriman kurir.
- Tidak menggunakan SDK peta interaktif berbayar (lokasi mengandalkan koordinat GPS dan patokan alamat kos/gang).
- Tidak menyediakan fitur chat *real-time* antar pengguna.
