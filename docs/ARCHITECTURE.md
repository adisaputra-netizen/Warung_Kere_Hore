# Dokumen Arsitektur Teknis (`ARCHITECTURE.md`) — Warung Kere Hore

Dokumen ini mendefinisikan arsitektur berlapis aplikasi, struktur modul & kontrak integrasi lintas anggota, skema relasional + kebijakan keamanan **Supabase (PostgreSQL, RLS, & Storage)**, serta skema **SQLite Lokal (`sqflite`)** pada aplikasi **Warung Kere Hore**.

---

## 1. Pola Arsitektur Wajib: `Screen -> Provider -> Repository`

Sesuai kontrak pada `AGENTS.md`, seluruh fitur di aplikasi ini wajib memisahkan tanggung jawab ke dalam tiga lapisan tegas:

```mermaid
flowchart LR
    UI["Screen (*_screen.dart)"]
    PROV["Provider (*_provider.dart)"]
    REPO["Repository (*_repository.dart)"]
    SUPA["Supabase (Auth, DB + RLS, Storage)"]
    SQLITE["SQLite Lokal (sqflite)"]
    DEVICE["Device API (Camera & GPS)"]

    UI -->|"Validasi Input & Trigger Aksi"| PROV
    PROV -->|"Notify State (Loading/Data/Empty/Error)"| UI
    PROV -->|"Panggil Kontrak Abstract Repo"| REPO
    REPO -->|"Online CRUD, Auth, Upload"| SUPA
    REPO -->|"Offline CRUD (Multi-User)"| SQLITE
    REPO -->|"Ambil Foto / Koordinat"| DEVICE
```

### Tanggung Jawab Tiap Lapisan & Dukungan Automated Test
1. **Screen (`lib/features/<modul>/screens/*_screen.dart`)**
   - Merender komponen UI Flutter dan menangani interaksi pengguna.
   - Wajib menangani **4 aspek kualitas**: (1) **Validasi Input**, (2) **State Loading**, (3) **Empty State**, dan (4) **Pesan Error** ramah pengguna (`SnackBar` / banner + opsi *Coba Lagi*).
   - **Larangan keras:** Dilarang mengimpor atau memanggil `Supabase.instance.client` maupun `sqflite` secara langsung di dalam `*_screen.dart`.
2. **Provider (`lib/features/<modul>/providers/*_provider.dart`)**
   - Turunan `ChangeNotifier` yang menyimpan state layar (`isLoading`, `errorMessage`, data, filter aktif, kalkulasi *Smart Budget Matcher*).
   - Menerima **kontrak abstrak Repository** melalui *constructor* (Dependency Injection), menangkap `Exception` menjadi pesan error bersih, dan memanggil `notifyListeners()`.
3. **Repository (`lib/features/<modul>/data/*_repository.dart`)**
   - Setiap modul mendefinisikan `abstract interface class` (mis. `AuthRepository`, `BudgetRepository`, `WarungCatalogRepository`, `WarungSubmitRepository`, `ReviewCuratorRepository`) beserta implementasi konkretnya (`Supabase*Repository` / `Local*Repository`).
   - Pola kontrak abstrak ini memungkinkan **automated unit/widget test memakai *fake repository*** di folder `test/` tanpa koneksi Supabase asli.

---

## 2. Struktur Direktori, Paket Resmi, & Konfigurasi Core

```text
warung_kere_hore/
├── AGENTS.md                   # Kontrak wajib agen AI & aturan ai-log (Worksheet 11b)
├── README.md                   # Panduan proyek, cara run --dart-define, & daftar tim
├── supabase/
│   └── schema.sql              # Script SQL lengkap: DDL, RLS, Trigger, Storage, & Seed Data
├── docs/
│   ├── input/ide.md            # Catatan ide awal & klarifikasi masalah
│   ├── PRD.md                  # Spesifikasi produk & aturan bisnis
│   ├── ARCHITECTURE.md         # Arsitektur teknis, ERD, RLS, SQLite, & kontrak integrasi
│   ├── TASKS.md                # Pemetaan 15 screen aktif, kriteria uji, & status tim
│   └── ai-log/                 # Log otomatis per anggota (<NIM_atau_Nama>.md)
├── lib/
│   ├── core/
│   │   ├── config/             # EnvConfig via String.fromEnvironment (--dart-define)
│   │   ├── constants/          # AppConstants (kosAreas, kategori, jenis, porsi, getRatingLabel)
│   │   ├── database/           # SqliteHelper singleton & migrasi 3 tabel lokal
│   │   ├── models/             # Model data bersama lintas modul (UserProfile, Warung, dll.)
│   │   └── routes/             # Konstanta Named Routes & argumen navigasi antar fitur
│   ├── features/
│   │   ├── auth_profile/       # Anggota 1: Login, Register, Profil & About 5 NIM
│   │   ├── budget_tracker/     # Anggota 2: Smart Budget Matcher, Catat Pengeluaran, Rekap
│   │   ├── warung_catalog/     # Anggota 3: Beranda Katalog, Filter Berlapis, Detail Warung
│   │   ├── warung_submit/      # Anggota 4: Form Warung & Kamera, GPS & Patokan, Draft Offline
│   │   └── review_curator/     # Anggota 5: Form Review 1-10, Daftar Ulasan, Moderasi Kurator
│   └── main.dart               # Entry point, MultiProvider, AuthGate, & BottomNavigation Shell
└── test/                       # Unit & widget test memakai fake repository
```

### Keamanan Kredensial (`lib/core/config/env_config.dart`)
Kredensial Supabase **dilarang keras di-hardcode** dan wajib dibaca melalui `--dart-define`:
```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```
> **Catatan:** Pada Supabase versi terbaru, nilai `SUPABASE_ANON_KEY` diisi menggunakan **Publishable Key** (`sb_publishable_...`) dari **Project Settings → API Keys**, lalu diteruskan ke parameter `publishableKey` pada `Supabase.initialize(...)`.

### Daftar Dependensi Resmi (`pubspec.yaml`) & Izin Android (`AndroidManifest.xml`)
- **Paket utama:** `material_ui`, `supabase_flutter`, `provider`, `sqflite`, `path`, `image_picker`, `geolocator`, `intl` (opsional `path_provider` untuk menyalin foto draft offline ke direktori permanen aplikasi).
- **Izin Android (`android/app/src/main/AndroidManifest.xml`):**
  - `android.permission.INTERNET`
  - `android.permission.CAMERA`
  - `android.permission.ACCESS_FINE_LOCATION` & `android.permission.ACCESS_COARSE_LOCATION`

---

## 3. Kontrak Integrasi Lintas Fitur (*Shared Layer*)

Agar 5 anggota dapat bekerja paralel tanpa *merge conflict* maupun pelanggaran isolasi folder `lib/features/`:

### 3.1. Model Data Bersama (`lib/core/models/`)
Model inti disimpan terpusat agar seragam di seluruh modul:
- `UserProfile` (`id`, `fullName`, `email`, `kosLocation`, `role`, `createdAt`)
- `Warung` (`id`, `submittedBy`, `name`, `halalStatus`, `priceMin`, `priceMax`, `addressLandmark`, `latitude`, `longitude`, `photoUrl`, `status`, `curatorNote`, `verifiedBy`, `createdAt`, `updatedAt`, plus properti agregasi opsional `avgScore`, `reviewCount`, `dominantPortion`)
- `WarungMenu` (`id`, `warungId`, `menuName`, `price`, `category`, `foodType`)
- `Review` (`id`, `warungId`, `userId`, `reviewerName`, `score`, `tasteLabel`, `portionSize`, `comment`, `createdAt`)
- `DailyBudget`, `DailyExpense`, dan `OfflineWarungDraft` (semuanya menyertakan `userId`)

### 3.2. App Shell & Daftar Named Routes (`lib/core/routes/app_routes.dart`)
- **Auth Gate (`main.dart`):** Bila belum login → arahkan ke `/login`; bila sudah login → tampilkan **Main Shell** dengan 4 tab `BottomNavigationBar`:
  1. **Beranda** → Screen 7 (`WarungHomeScreen`)
  2. **Budget** → Screen 4 (`BudgetCalculatorScreen`)
  3. **Tambah** → Screen 10 (`WarungFormScreen`)
  4. **Profil** → Screen 3 (`ProfileScreen`)
- **Kontrak Named Routes & Argumen Lintas Fitur:**

| Route | Screen Tujuan | Pengirim Utama | Argumen Wajib / Opsional |
| :--- | :--- | :--- | :--- |
| `/login` | Screen 1 (`LoginScreen`) | AuthGate / Logout | — |
| `/register` | Screen 2 (`RegisterScreen`) | Screen 1 | — |
| `/profile` | Screen 3 (`ProfileScreen`) | Tab Profil | — |
| `/budget-calculator` | Screen 4 (`BudgetCalculatorScreen`) | Tab Budget | — |
| `/add-expense` | Screen 5 (`AddExpenseScreen`) | Screen 4 / Screen 6 | `budgetDate` (opsional) |
| `/budget-history` | Screen 6 (`BudgetHistoryScreen`) | Screen 4 | — |
| `/warung-home` | Screen 7 (`WarungHomeScreen`) | Tab Beranda | — |
| `/warung-filter` | Screen 8 (`WarungFilterScreen`) | Screen 7 / Screen 4 | `initialMaxPrice` (opsional `int`) |
| `/warung-detail` | Screen 9 (`WarungDetailScreen`) | Screen 7 / Screen 8 | `warungId` (`String`, wajib) |
| `/warung-form` | Screen 10 (`WarungFormScreen`) | Tab Tambah / Screen 12 | `initialDraft` / `resubmitWarung` (opsional) |
| `/location-picker` | Screen 11 (`LocationPickerScreen`) | Screen 10 | `initialLandmark`, `lat`, `lng` (opsional) |
| `/warung-drafts` | Screen 12 (`WarungDraftStatusScreen`) | Screen 10 / Screen 3 | — |
| `/write-review` | Screen 13 (`WriteReviewScreen`) | Screen 9 / Screen 14 | `warungId` (`String`), `warungName` (`String`) |
| `/warung-reviews` | Screen 14 (`WarungReviewsScreen`) | Screen 9 | `warungId` (`String`), `warungName` (`String`) |
| `/curator-moderation` | Screen 15 (`CuratorModerationScreen`) | Screen 3 (khusus `KURATOR`) | — |

### 3.3. Komunikasi Lintas Provider & Agregasi Rating
- **Budget → Katalog (`BudgetProvider` → `WarungCatalogProvider`):** `BudgetProvider` mengekspos getter `int? get activeMaxPerMeal`. Pada Screen 7 (*chip Smart Budget Matcher*) dan Screen 4 (tombol *"Cari Warung Sesuai Saldo"*), UI membaca `activeMaxPerMeal` lalu meneruskannya sebagai parameter ke `WarungCatalogProvider.applyBudgetLimit(maxPrice)` tanpa mengubah folder fitur anggota lain.
- **Detail Warung → Ringkasan Rating (`TASK-09`):** `WarungCatalogRepository` membaca rata-rata skor dan ringkasan porsi melalui query *read-only* ke tabel `reviews` (atau PostgreSQL view `public.warung_rating_summary`) tanpa mengimpor file dari `lib/features/review_curator/`.

---

## 4. Arsitektur Database Cloud — Supabase (PostgreSQL, RLS, & Storage)

### 4.1. Diagram Relasi Entitas (ERD Supabase)

```mermaid
erDiagram
    PROFILES ||--o{ WARUNGS : "mengajukan / memverifikasi"
    PROFILES ||--o{ REVIEWS : "menulis"
    WARUNGS ||--|{ WARUNG_MENUS : "memiliki daftar menu"
    WARUNGS ||--o{ REVIEWS : "menerima ulasan"

    PROFILES {
        uuid id PK
        text full_name
        text email
        text kos_location
        text role "MAHASISWA | KURATOR"
        timestamptz created_at
    }

    WARUNGS {
        uuid id PK
        uuid submitted_by FK
        text name
        text halal_status "HALAL | NON_HALAL"
        int price_min
        int price_max
        text address_landmark "WAJIB (Patokan Kos/Gang)"
        float8 latitude "NULLABLE"
        float8 longitude "NULLABLE"
        text photo_url "NULLABLE"
        text status "PENDING | APPROVED | REJECTED"
        text curator_note "NULLABLE"
        uuid verified_by FK "NULLABLE"
        timestamptz created_at
        timestamptz updated_at
    }

    WARUNG_MENUS {
        uuid id PK
        uuid warung_id FK
        text menu_name
        int price
        text category "Makanan Berat | Lauk/Lalapan | Mie/Kuah | Minuman/Jajanan"
        text food_type "Ayam | Ikan | Babi | Tahu/Tempe | Sayur"
        timestamptz created_at
    }

    REVIEWS {
        uuid id PK
        uuid warung_id FK
        uuid user_id FK
        int score "1..10"
        text taste_label "Enak | Lumayan | Kurang Enak | Busuk"
        text portion_size "Porsi Kuli/Banyak | Pas | Sedikit"
        text comment
        timestamptz created_at
    }
```

### 4.2. Spesifikasi Tabel, Constraint, & Index Supabase (`supabase/schema.sql`)

1. **`profiles`**
   - `id`: `UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE`
   - `full_name`: `TEXT NOT NULL`
   - `email`: `TEXT NOT NULL`
   - `kos_location`: `TEXT NOT NULL` *(Area/patokan kos mahasiswa di Singaraja)*
   - `role`: `TEXT NOT NULL DEFAULT 'MAHASISWA' CHECK (role IN ('MAHASISWA', 'KURATOR'))`
   - `created_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`

2. **`warungs`**
   - `id`: `UUID PRIMARY KEY DEFAULT gen_random_uuid()`
   - `submitted_by`: `UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE`
   - `name`: `TEXT NOT NULL CHECK (char_length(trim(name)) > 0)`
   - `halal_status`: `TEXT NOT NULL CHECK (halal_status IN ('HALAL', 'NON_HALAL'))`
   - `price_min`: `INTEGER NOT NULL CHECK (price_min > 0)`
   - `price_max`: `INTEGER NOT NULL CHECK (price_max >= price_min)`
   - `address_landmark`: `TEXT NOT NULL CHECK (char_length(trim(address_landmark)) > 0)` *(Wajib diisi meskipun GPS mati/ditolak)*
   - `latitude`: `DOUBLE PRECISION NULL`
   - `longitude`: `DOUBLE PRECISION NULL`
   - `photo_url`: `TEXT NULL`
   - `status`: `TEXT NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED'))`
   - `curator_note`: `TEXT NULL`
   - `verified_by`: `UUID NULL REFERENCES profiles(id) ON DELETE SET NULL`
   - `created_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`
   - `updated_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()` *(diperbarui otomatis via trigger `before update`)*
   - **Index:** `idx_warungs_catalog ON warungs (status, halal_status, price_min)`

3. **`warung_menus`**
   - `id`: `UUID PRIMARY KEY DEFAULT gen_random_uuid()`
   - `warung_id`: `UUID NOT NULL REFERENCES warungs(id) ON DELETE CASCADE`
   - `menu_name`: `TEXT NOT NULL CHECK (char_length(trim(menu_name)) > 0)`
   - `price`: `INTEGER NOT NULL CHECK (price > 0)`
   - `category`: `TEXT NOT NULL CHECK (category IN ('Makanan Berat', 'Lauk/Lalapan', 'Mie/Kuah', 'Minuman/Jajanan'))`
   - `food_type`: `TEXT NOT NULL CHECK (food_type IN ('Ayam', 'Ikan', 'Babi', 'Tahu/Tempe', 'Sayur'))`
   - `created_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`
   - **Index:** `idx_warung_menus_filter ON warung_menus (warung_id, category, food_type)`

4. **`reviews`**
   - `id`: `UUID PRIMARY KEY DEFAULT gen_random_uuid()`
   - `warung_id`: `UUID NOT NULL REFERENCES warungs(id) ON DELETE CASCADE`
   - `user_id`: `UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE`
   - `score`: `INTEGER NOT NULL CHECK (score BETWEEN 1 AND 10)`
   - `taste_label`: `TEXT NOT NULL CHECK (taste_label IN ('Enak', 'Lumayan', 'Kurang Enak', 'Busuk'))`
   - `portion_size`: `TEXT NOT NULL CHECK (portion_size IN ('Porsi Kuli/Banyak', 'Pas', 'Sedikit'))`
   - `comment`: `TEXT NOT NULL DEFAULT ''`
   - `created_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`
   - **Constraint Anti-Spam:** `CONSTRAINT unique_warung_user_review UNIQUE (warung_id, user_id)`
   - **Constraint Anti-Manipulasi Label:**
     ```sql
     CONSTRAINT chk_score_taste_label CHECK (
       (score BETWEEN 9 AND 10 AND taste_label = 'Enak') OR
       (score BETWEEN 6 AND 8  AND taste_label = 'Lumayan') OR
       (score BETWEEN 3 AND 5  AND taste_label = 'Kurang Enak') OR
       (score BETWEEN 1 AND 2  AND taste_label = 'Busuk')
     )
     ```
   - **Index:** `idx_reviews_warung ON reviews (warung_id, created_at DESC)`

### 4.3. Kebijakan Row Level Security (RLS) 2 Peran (`MAHASISWA` & `KURATOR`)

Fungsi bantu pemeriksa peran Kurator di PostgreSQL (`SECURITY DEFINER`):
```sql
CREATE OR REPLACE FUNCTION public.is_kurator()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'KURATOR'
  );
$$;
```

| Tabel | Operasi | Kebijakan RLS (`USING` / `WITH CHECK`) |
| :--- | :---: | :--- |
| **`profiles`** | `SELECT` | Semua pengguna terautentikasi (`auth.uid() IS NOT NULL`) dapat membaca profil dasar (nama pengulas/pengaju). |
| **`profiles`** | `INSERT` | Hanya pemilik akun (`auth.uid() = id`). |
| **`profiles`** | `UPDATE` | Hanya pemilik akun (`auth.uid() = id`) **dengan penguncian kolom `role`**: `WITH CHECK (auth.uid() = id AND role = (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()))` agar `MAHASISWA` tidak dapat menaikkan perannya sendiri menjadi `KURATOR`. |
| **`warungs`** | `SELECT` | **Publik (`MAHASISWA`):** Hanya baris `status = 'APPROVED'` **atau** pengajuan miliknya (`submitted_by = auth.uid()`).<br>**Moderasi (`KURATOR`):** `public.is_kurator() = true` dapat membaca seluruh baris (`PENDING`, `APPROVED`, `REJECTED`). |
| **`warungs`** | `INSERT` | Pengguna terautentikasi dengan `submitted_by = auth.uid()` dan **wajib** `status = 'PENDING'`. |
| **`warungs`** | `UPDATE` | **Hanya Kurator (`public.is_kurator() = true`)** untuk mengubah `status` (`APPROVED`/`REJECTED`), mengoreksi `halal_status`/harga, mengisi `curator_note` dan `verified_by = auth.uid()`. |
| **`warungs`** | `DELETE` | Hanya pengaju sendiri selama status masih `PENDING` (`submitted_by = auth.uid() AND status = 'PENDING'`) **atau** `KURATOR` (`public.is_kurator() = true`). |
| **`warung_menus`** | `SELECT` | Dapat dibaca jika `warung_id` induknya boleh diakses pengguna (warung `APPROVED`, pengaju asli, atau `KURATOR`). |
| **`warung_menus`** | `INSERT` | Pengaju pemilik warung **hanya saat status induk masih `PENDING`** (`warungs.submitted_by = auth.uid() AND warungs.status = 'PENDING'`) **atau** `KURATOR`. |
| **`warung_menus`** | `UPDATE` / `DELETE` | Hanya `KURATOR` (`public.is_kurator() = true`). |
| **`reviews`** | `SELECT` | Semua pengguna terautentikasi untuk warung berstatus `APPROVED`. |
| **`reviews`** | `INSERT` | Pengguna terautentikasi (`user_id = auth.uid()`) hanya untuk warung `APPROVED`, dikunci oleh `UNIQUE(warung_id, user_id)`. |
| **`reviews`** | `UPDATE` / `DELETE` | Hanya penulis ulasan sendiri (`user_id = auth.uid()`). |

### 4.4. Arsitektur Supabase Storage (`warung-photos`)
- **Nama Bucket:** `warung-photos` (Public read bucket untuk tampilan gambar cepat di katalog, dengan proteksi tulis berbasis RLS `storage.objects`).
- **Format Path File:** `<user_id>/<timestamp_ms>.jpg` (memastikan kepemilikan file mudah diverifikasi).
- **Optimasi Upload:** Foto dikompres di klien sebelum diunggah (`maxWidth: 1080`, `imageQuality: 75`, batas maksimal `2 MB`, MIME `image/jpeg` atau `image/png`).
- **Policy `storage.objects`:**
  - `SELECT`: Diizinkan pada bucket `warung-photos`.
  - `INSERT`: Hanya pengguna terautentikasi (`auth.uid() IS NOT NULL`) pada folder miliknya sendiri (`(storage.foldername(name))[1] = auth.uid()::text`).
  - `DELETE`: Hanya pemilik folder atau `public.is_kurator()`.

---

## 5. Arsitektur Database Lokal — SQLite (`sqflite`)

Database SQLite lokal (`warung_kere_hore.db`) dikelola terpusat oleh `SqliteHelper` di `lib/core/database/sqlite_helper.dart` dan hanya diakses melalui `Repository` pada modul `budget_tracker` dan `warung_submit`.

> **Catatan Isolasi Multi-Akun (Migrasi Skema v1 → v2):**
> Untuk memastikan pengujian silang **2 akun berbeda pada 1 ponsel** (mis. logout Akun A lalu login Akun B) tidak mencampur data budget maupun draft offline, ketiga tabel SQLite wajib menyertakan kolom `user_id TEXT NOT NULL`. Implementasi `sqlite_helper.dart` awal (`databaseVersion = 1`) perlu diperbarui ke `databaseVersion = 2` (dengan `onUpgrade`) sebelum fitur `TASK-04` dan `TASK-12` diintegrasikan.

### 5.1. Tabel `daily_budgets`
Menyimpan target saldo makan harian dan frekuensi makan pengguna per tanggal kalender untuk fitur *Smart Budget Matcher*.

```sql
CREATE TABLE daily_budgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,                 -- UUID pengguna aktif (isolasi multi-akun)
  budget_date TEXT NOT NULL,             -- Format ISO 'YYYY-MM-DD'
  total_budget INTEGER NOT NULL,         -- Total saldo harian (Rp), misal 20000
  meal_target INTEGER NOT NULL,          -- Target frekuensi makan (>= 1), misal 2
  max_per_meal INTEGER NOT NULL,         -- Batas awal per porsi (Rp), misal 10000
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE(user_id, budget_date)
);
```

### 5.2. Tabel `daily_expenses`
Menyimpan setiap transaksi pengeluaran makan harian secara offline. Pengeluaran tetap dapat dicatat meskipun `daily_budgets` hari ini belum diatur (UI menampilkan status *"Budget hari ini belum diatur"* agar pencatatan tidak terblokir).

```sql
CREATE TABLE daily_expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,                 -- UUID pengguna aktif
  budget_date TEXT NOT NULL,             -- Mengacu pada daily_budgets.budget_date ('YYYY-MM-DD')
  warung_name TEXT NOT NULL,             -- Nama warung tempat makan
  menu_name TEXT NOT NULL,               -- Menu makanan/minuman yang dibeli
  amount INTEGER NOT NULL,               -- Nominal pengeluaran (Rp)
  meal_session TEXT NOT NULL,            -- 'Sarapan' | 'Makan Siang' | 'Makan Malam' | 'Jajan'
  note TEXT,                             -- Catatan opsional
  created_at TEXT NOT NULL
);
```
*Aturan hitung:* `Sarapan`, `Makan Siang`, dan `Makan Malam` mengurangi `Sisa Saldo` dan `Sisa Target Makan`; `Jajan` hanya mengurangi `Sisa Saldo`.

### 5.3. Tabel `offline_warung_drafts`
Menyimpan draft pengajuan warung baru beserta path foto lokal ketika mahasiswa berada di area sinyal mati.

```sql
CREATE TABLE offline_warung_drafts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,                 -- UUID pengaju agar tidak tersinkron oleh akun lain
  name TEXT NOT NULL,
  halal_status TEXT NOT NULL,            -- 'HALAL' | 'NON_HALAL'
  price_min INTEGER NOT NULL,
  price_max INTEGER NOT NULL,
  menus_json TEXT NOT NULL,              -- Serialisasi JSON daftar menu awal (warung_menus)
  address_landmark TEXT NOT NULL,        -- WAJIB: Patokan alamat kos/gang manual
  latitude REAL,                         -- NULLABLE jika GPS mati / izin lokasi ditolak
  longitude REAL,                        -- NULLABLE jika GPS mati / izin lokasi ditolak
  local_photo_path TEXT,                 -- Path file foto lokal (disalin dari cache bila perlu)
  last_sync_error TEXT,                  -- Pesan gagal sinkronisasi terakhir (jika ada)
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
```

### 5.4. Alur Sinkronisasi Offline Draft ke Supabase
1. Saat submit pada `warung_submit`, `Repository` mengompres dan mengunggah foto ke bucket `warung-photos`, lalu melakukan `INSERT` ke `warungs` (`status = 'PENDING'`) dan `warung_menus`.
2. Jika perangkat offline atau pengguna memilih **Simpan Draft Offline**, data disimpan ke `offline_warung_drafts` milik `user_id` aktif (tetap mewajibkan validasi `address_landmark` terisi dan konsistensi `Babi -> NON_HALAL`).
3. Ketika sinyal kembali tersedia, pada **Screen 12 (Draft Warung Offline & Status Pengajuan)** pengguna menekan aksi sinkronisasi: `Repository` memvalidasi file foto lokal masih ada, mengunggah foto ke `warung-photos`, mengirim data ke Supabase, lalu menghapus baris draft lokal (dan file foto lokal sementara) setelah transaksi cloud sukses.
