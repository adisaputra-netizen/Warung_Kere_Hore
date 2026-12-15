# Dokumen Arsitektur Teknis (`ARCHITECTURE.md`) — Warung Kere Hore

Dokumen ini mendefinisikan arsitektur berlapis aplikasi, struktur modul kode, skema relasional & kebijakan keamanan **Supabase (Cloud PostgreSQL + RLS)**, serta skema **SQLite Lokal (`sqflite`)** pada aplikasi **Warung Kere Hore**.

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
    PROV -->|"Panggil Operasi Bisnis/Data"| REPO
    REPO -->|"Online CRUD & Auth"| SUPA
    REPO -->|"Offline CRUD"| SQLITE
    REPO -->|"Ambil Foto / Koordinat"| DEVICE
```

### Tanggung Jawab Tiap Lapisan
1. **Screen (`lib/features/<modul>/screens/*_screen.dart`)**
   - Merender komponen UI Flutter dan menangani interaksi pengguna.
   - Menangani **4 aspek kualitas wajib**:
     1. **Validasi Input** form sebelum memanggil `Provider`.
     2. **State Loading** (`CircularProgressIndicator` / tombol nonaktif saat proses berjalan).
     3. **Empty State** informatif ketika data kosong.
     4. **Pesan Error** ramah pengguna (`SnackBar` / banner + opsi coba lagi).
   - **Larangan keras:** Dilarang mengimpor atau memanggil `Supabase.instance.client` maupun `sqflite` secara langsung di dalam file `*_screen.dart`.
2. **Provider (`lib/features/<modul>/providers/*_provider.dart`)**
   - Turunan `ChangeNotifier` yang menyimpan state layar (`isLoading`, `errorMessage`, daftar item, filter aktif, kalkulasi *Smart Budget Matcher*).
   - Mengorkestrasi pemanggilan method pada `Repository`, menangkap `Exception`, mengubahnya menjadi state error yang bersih, dan memanggil `notifyListeners()`.
3. **Repository (`lib/features/<modul>/data/*_repository.dart`)**
   - Satu-satunya lapisan yang diizinkan berinteraksi dengan klien Supabase, helper SQLite lokal (`lib/core/database/`), `geolocator`, dan `image_picker`.
   - Mengonversi payload Map/JSON dari Supabase atau baris SQLite ke model data Dart yang bertipe jelas.

---

## 2. Struktur Direktori & Konfigurasi Core

```text
lib/
├── core/
│   ├── config/        # Inisialisasi Supabase via String.fromEnvironment (--dart-define)
│   ├── constants/     # Konstanta kategori, jenis makanan, label skor 1-10, tema warna
│   └── database/      # Singleton SQLite helper & migrasi tabel lokal (sqflite)
├── features/
│   ├── auth_profile/  # Anggota 1: Login, Register (Lokasi Kos & Role), Profil & About 5 NIM
│   │   ├── data/
│   │   ├── providers/
│   │   └── screens/
│   ├── budget_tracker/# Anggota 2: Smart Budget Matcher, Catat Pengeluaran, Rekap Harian
│   │   ├── data/
│   │   ├── providers/
│   │   └── screens/
│   ├── warung_catalog/# Anggota 3: Beranda Katalog, Filter Berlapis, Detail Warung & Menu
│   │   ├── data/
│   │   ├── providers/
│   │   └── screens/
│   ├── warung_submit/ # Anggota 4: Form Warung & Kamera, GPS & Patokan Kos, Draft Offline
│   │   ├── data/
│   │   ├── providers/
│   │   └── screens/
│   └── review_curator/# Anggota 5: Form Review 1-10 & Porsi, Daftar Ulasan, Moderasi Kurator
│       ├── data/
│       ├── providers/
│       └── screens/
└── main.dart          # Entry point, MultiProvider registration, & Splash/Auth Gate
```

### Keamanan Kredensial (`lib/core/config/`)
Kredensial Supabase **dilarang keras di-hardcode** dan wajib dibaca saat runtime/build melalui `--dart-define`:
```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

---

## 3. Arsitektur Database Cloud — Supabase (PostgreSQL & RLS)

### 3.1. Diagram Relasi Entitas (ERD Supabase)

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

### 3.2. Spesifikasi Tabel & Constraint Supabase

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
   - `name`: `TEXT NOT NULL`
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
   - `updated_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`

3. **`warung_menus`**
   - `id`: `UUID PRIMARY KEY DEFAULT gen_random_uuid()`
   - `warung_id`: `UUID NOT NULL REFERENCES warungs(id) ON DELETE CASCADE`
   - `menu_name`: `TEXT NOT NULL`
   - `price`: `INTEGER NOT NULL CHECK (price > 0)`
   - `category`: `TEXT NOT NULL CHECK (category IN ('Makanan Berat', 'Lauk/Lalapan', 'Mie/Kuah', 'Minuman/Jajanan'))`
   - `food_type`: `TEXT NOT NULL CHECK (food_type IN ('Ayam', 'Ikan', 'Babi', 'Tahu/Tempe', 'Sayur'))`
   - `created_at`: `TIMESTAMPTZ NOT NULL DEFAULT now()`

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

### 3.3. Kebijakan Row Level Security (RLS) 2 Peran (`MAHASISWA` & `KURATOR`)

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
| **`profiles`** | `SELECT` | Semua pengguna terautentikasi (`auth.uid() IS NOT NULL`) dapat membaca profil dasar (untuk menampilkan nama pengulas/pengaju). |
| **`profiles`** | `INSERT` | Hanya pemilik akun (`auth.uid() = id`). |
| **`profiles`** | `UPDATE` | Hanya pemilik akun (`auth.uid() = id`) untuk memperbarui nama dan `kos_location`. |
| **`warungs`** | `SELECT` | **Katalog Publik (`MAHASISWA`):** Hanya baris dengan `status = 'APPROVED'`, **atau** baris pengajuan miliknya sendiri (`submitted_by = auth.uid()`).<br>**Moderasi (`KURATOR`):** `public.is_kurator() = true` dapat membaca seluruh baris (`PENDING`, `APPROVED`, `REJECTED`). |
| **`warungs`** | `INSERT` | Pengguna terautentikasi dengan `submitted_by = auth.uid()` dan **wajib** `status = 'PENDING'`. |
| **`warungs`** | `UPDATE` | **Hanya Kurator (`public.is_kurator() = true`)** yang dapat mengubah `status` menjadi `'APPROVED'` / `'REJECTED'`, mengoreksi `halal_status` atau kewajaran harga, serta mengisi `curator_note` dan `verified_by = auth.uid()`. |
| **`warung_menus`** | `SELECT` | Dapat dibaca jika `warung_id` induknya dapat diakses oleh pengguna (warung `APPROVED`, pengaju asli, atau `KURATOR`). |
| **`warung_menus`** | `INSERT` | Pengaju pemilik warung (`warungs.submitted_by = auth.uid()` saat pengajuan) atau `KURATOR`. |
| **`warung_menus`** | `UPDATE` / `DELETE` | Hanya `KURATOR` (`public.is_kurator() = true`). |
| **`reviews`** | `SELECT` | Dapat dibaca oleh semua pengguna terautentikasi untuk warung berstatus `APPROVED`. |
| **`reviews`** | `INSERT` | Pengguna terautentikasi (`user_id = auth.uid()`) hanya untuk warung `APPROVED`, dikunci oleh `UNIQUE(warung_id, user_id)`. |
| **`reviews`** | `UPDATE` / `DELETE` | Hanya penulis ulasan sendiri (`user_id = auth.uid()`). |

---

## 4. Arsitektur Database Lokal — SQLite (`sqflite`)

Database SQLite lokal dikelola secara terpusat di `lib/core/database/` dan hanya diakses melalui `Repository` pada modul `budget_tracker` serta `warung_submit`. Terdapat **3 tabel lokal**:

### 4.1. Tabel `daily_budgets`
Menyimpan target saldo makan harian dan frekuensi makan pengguna per tanggal kalender untuk fitur *Smart Budget Matcher*.

```sql
CREATE TABLE daily_budgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  budget_date TEXT NOT NULL UNIQUE,      -- Format ISO 'YYYY-MM-DD'
  total_budget INTEGER NOT NULL,         -- Total saldo harian (Rp), misal 20000
  meal_target INTEGER NOT NULL,          -- Target frekuensi makan (>= 1), misal 2
  max_per_meal INTEGER NOT NULL,         -- Batas awal per porsi (Rp), misal 10000
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
```

### 4.2. Tabel `daily_expenses`
Menyimpan setiap transaksi pengeluaran makan harian secara offline dan berelasi secara logis ke `daily_budgets.budget_date`.

```sql
CREATE TABLE daily_expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  budget_date TEXT NOT NULL,             -- Mengacu pada daily_budgets.budget_date ('YYYY-MM-DD')
  warung_name TEXT NOT NULL,             -- Nama warung tempat makan
  menu_name TEXT NOT NULL,               -- Menu makanan/minuman yang dibeli
  amount INTEGER NOT NULL,               -- Nominal pengeluaran (Rp)
  meal_session TEXT NOT NULL,            -- 'Sarapan' | 'Makan Siang' | 'Makan Malam' | 'Jajan'
  note TEXT,                             -- Catatan opsional
  created_at TEXT NOT NULL
);
```

### 4.3. Tabel `offline_warung_drafts`
Menyimpan draft pengajuan warung baru beserta path foto lokal ketika mahasiswa sedang berada di area sinyal mati.

```sql
CREATE TABLE offline_warung_drafts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  halal_status TEXT NOT NULL,            -- 'HALAL' | 'NON_HALAL'
  price_min INTEGER NOT NULL,
  price_max INTEGER NOT NULL,
  menus_json TEXT NOT NULL,              -- Serialisasi JSON daftar menu awal (warung_menus)
  address_landmark TEXT NOT NULL,        -- WAJIB: Patokan alamat kos/gang manual
  latitude REAL,                         -- NULLABLE jika GPS mati / izin lokasi ditolak
  longitude REAL,                        -- NULLABLE jika GPS mati / izin lokasi ditolak
  local_photo_path TEXT,                 -- Path file foto lokal dari image_picker
  last_sync_error TEXT,                  -- Pesan gagal sinkronisasi terakhir (jika ada)
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
```

### 4.4. Alur Sinkronisasi Offline Draft ke Supabase
1. Saat submit pada `warung_submit`, `Repository` mencoba mengunggah foto ke bucket Supabase Storage serta melakukan `INSERT` ke `warungs` (`status = 'PENDING'`) dan `warung_menus`.
2. Jika perangkat offline atau pengguna memilih **Simpan Draft Offline**, data disimpan ke tabel SQLite `offline_warung_drafts` (dengan tetap mewajibkan validasi `address_landmark` terisi dan konsistensi `Babi -> NON_HALAL`).
3. Ketika sinyal kembali tersedia, pada **Screen 12 (Draft Warung Offline & Status Pengajuan)** pengguna menekan aksi sinkronisasi: `Repository` membaca baris `offline_warung_drafts`, mengunggah foto lokal, mengirim data ke Supabase, lalu menghapus baris draft lokal tersebut setelah transaksi cloud berhasil.
