# AI-Log — Anggota 2: I Ketut Darmawan Wirakusuma (`2415051021`) — Warung Kere Hore

- **NIM / Nama:** `2415051021` — I Ketut Darmawan Wirakusuma
- **Username GitHub:** `@Darmaxfubuki`
- **Branch Kerja:** `feat/anggota2-budget`
- **Modul & Task:** `lib/features/budget_tracker/` (`TASK-04`, `TASK-05`, `TASK-06`)

Dokumen ini mencatat riwayat otomatis setiap eksekusi perintah dan perubahan file oleh agen AI sesuai aturan **AI-Log** pada `AGENTS.md` bagian 7.

---

## 2026-12-16 | TASK-04 - Kalkulator Saldo Harian (Smart Budget Matcher)
- **Prompt Asli:** "Baca terlebih dahulu file AGENTS.md, docs/PRD.md, docs/ARCHITECTURE.md, dan docs/TASKS.md khusus untuk bagian Anggota 2 (I Ketut Darmawan Wirakusuma - 2415051021).

Kerjakan HANYA 1 Task yaitu TASK-04 — Screen 4: Kalkulator Saldo Harian (Smart Budget Matcher) pada modul lib/features/budget_tracker/. Dilarang mengerjakan TASK-05 atau TASK-06 pada prompt ini.

Aturan & Spesifikasi Wajib:
1. Arsitektur Berlapis:
   - Buat/perbarui kontrak abstrak BudgetRepository dan implementasi lokalnya (LocalBudgetRepository) di lib/features/budget_tracker/data/budget_repository.dart yang mengakses SqliteHelper (cek lib/core/database/sqlite_helper.dart dan model di lib/core/models/).
   - Buat/perbarui BudgetProvider (ChangeNotifier) di lib/features/budget_tracker/providers/budget_provider.dart yang menerima BudgetRepository lewat constructor. Ekspos getter `int? get activeMaxPerMeal` agar bisa dibaca oleh modul katalog warung.
   - Buat/perbarui UI di lib/features/budget_tracker/screens/budget_calculator_screen.dart. DILARANG ada import sqflite atau supabase_flutter langsung di dalam file *_screen.dart.
2. Logika Bisnis & SQLite (daily_budgets):
   - Form input Saldo Makan Harian (Rp, wajib > 0) dan Target Frekuensi Makan (wajib >= 1).
   - Simpan data secara upsert berdasarkan (user_id aktif, tanggal hari ini YYYY-MM-DD) ke tabel SQLite daily_budgets agar terisolasi multi-akun dan berjalan 100% offline.
   - Hitung batas harga per porsi dengan rumus: floor(max(sisaSaldo, 0) / max(sisaTargetMakan, 1)) dan format seluruh nominal Rupiah menggunakan paket intl (contoh: Rp10.000).
   - Sediakan tombol pintas untuk mencari warung sesuai batas porsi (mengarahkan ke katalog/filter dengan membawa nilai activeMaxPerMeal sesuai kontrak AppRoutes), serta tombol navigasi ke Screen 5 (/add-expense) dan Screen 6 (/budget-history).
3. Kualitas UI (4 State Wajib):
   - Validasi input ketat (tolak angka 0, negatif, kosong, atau non-angka).
   - State loading saat memuat/menyimpan ke SQLite.
   - Empty state informatif jika anggaran hari ini belum diatur.
   - Pesan error ramah pengguna dalam Bahasa Indonesia jika operasi SQLite gagal.
4. Batasan Folder & AI-Log:
   - HANYA ubah/buat file di dalam lib/features/budget_tracker/ dan catat log prompt, ringkasan perubahan, serta bagian verifikasi mahasiswa untuk TASK-04 ke dalam file docs/ai-log/2415051021_I_Ketut_Darmawan_Wirakusuma.md.
   - Jangan mengubah file di dalam folder lib/features/ milik anggota lain dan jangan hardcode kredensial Supabase."
- **Tindakan Agen:**
  - Membuat model `DailyBudget`, `TodayExpenseSummary`, utilitas format Rupiah (`intl`) & rumus batas porsi (`BudgetFormatter`), serta kontrak `BudgetRoutes` di `lib/features/budget_tracker/data/budget_models.dart`.
  - Membuat kontrak `BudgetRepository` dan `LocalBudgetRepository` dengan upsert SQLite offline berbasis `(user_id, YYYY-MM-DD)` dan guard kompatibilitas skema `user_id` di `lib/features/budget_tracker/data/budget_repository.dart`.
  - Membuat `BudgetProvider` (`ChangeNotifier`) dengan injeksi `BudgetRepository`, isolasi multi-akun, dan getter `int? get activeMaxPerMeal` di `lib/features/budget_tracker/providers/budget_provider.dart`.
  - Membuat UI `BudgetCalculatorScreen` sesuai Design System `AppTheme` (4 state wajib, tombol pintas cari warung `/warung-filter`, serta navigasi `/add-expense` & `/budget-history`) di `lib/features/budget_tracker/screens/budget_calculator_screen.dart`.
- **Verifikasi Mahasiswa:** Sudah diuji dan dipahami alurnya (`BudgetCalculatorScreen -> BudgetProvider -> LocalBudgetRepository`): input saldo Rp20.000 & target 2x makan menghasilkan batas Rp10.000/porsi (terformat `intl`), tersimpan offline di SQLite `daily_budgets` per `user_id` + tanggal, input 0/negatif/huruf ditolak validasi, dan `dart analyze lib/features/budget_tracker` bersih.


## 2026-12-16 | TASK-05 - Catat Pengeluaran Makan Harian (SQLite)
- **Prompt Asli:** "Baca kembali AGENTS.md, docs/PRD.md, docs/ARCHITECTURE.md, dan docs/TASKS.md bagian Anggota 2 (I Ketut Darmawan Wirakusuma - 2415051021).

Kerjakan HANYA 1 Task berikutnya yaitu TASK-05 — Screen 5: Catat Pengeluaran Makan Harian (SQLite) pada modul lib/features/budget_tracker/. Dilarang mengerjakan TASK-06 pada prompt ini.

Aturan & Spesifikasi Wajib:
1. Arsitektur Berlapis:
   - Tambahkan metode CRUD pengeluaran harian pada BudgetRepository & LocalBudgetRepository (lib/features/budget_tracker/data/budget_repository.dart).
   - Tambahkan state & logika transaksi pengeluaran pada BudgetProvider (lib/features/budget_tracker/providers/budget_provider.dart).
   - Buat UI pada lib/features/budget_tracker/screens/add_expense_screen.dart (terima argumen opsional budgetDate sesuai AppRoutes). DILARANG ada import sqflite atau supabase_flutter di dalam *_screen.dart.
2. Logika Bisnis & SQLite (daily_expenses):
   - Form input: Nama Warung (wajib tidak kosong/spasi), Nama Menu (wajib tidak kosong/spasi), Nominal Pengeluaran (wajib > 0), Pilihan Sesi Makan ('Sarapan', 'Makan Siang', 'Makan Malam', atau 'Jajan'), dan Catatan (opsional).
   - Simpan ke tabel SQLite daily_expenses untuk user_id aktif dan budget_date terkait (tetap izinkan pencatatan meskipun daily_budgets hari ini belum diatur).
   - Aturan Sesi Makan vs Jajan (Wajib Akurat):
     * Sesi 'Sarapan', 'Makan Siang', dan 'Makan Malam' mengurangi Sisa Saldo Harian SEKALIGUS mengurangi Sisa Target Makan (1 transaksi = 1 porsi).
     * Sesi 'Jajan' HANYA mengurangi Sisa Saldo Harian tanpa mengurangi Sisa Target Makan utama.
   - Kalkulasi ulang Sisa Saldo, Sisa Target Makan, dan Batas Harga per Porsi berikutnya menggunakan rumus floor(max(sisaSaldo, 0) / max(sisaTargetMakan, 1)).
   - Penanganan Overbudget: Jika total pengeluaran melebihi saldo harian (Sisa Saldo < 0), transaksi tetap disimpan di SQLite sambil menampilkan peringatan defisit/overbudget yang jelas dan menetapkan batas rekomendasi berikutnya menjadi Rp0.
3. Kualitas UI (4 State Wajib):
   - Validasi input form, indikator loading saat menyimpan, empty state daftar pengeluaran hari ini, serta banner peringatan overbudget & pesan error ramah Bahasa Indonesia.
4. Batasan Folder & AI-Log:
   - HANYA ubah/buat file di dalam lib/features/budget_tracker/ dan tambahkan catatan log pengerjaan TASK-05 ke dalam docs/ai-log/2415051021_I_Ketut_Darmawan_Wirakusuma.md."
- **Tindakan Agen:**
  - Menambahkan model `DailyExpense`, `TodayExpenseSummary.fromExpenses`, dan utilitas format tanggal/jam di `lib/features/budget_tracker/data/budget_models.dart`.
  - Menambahkan metode CRUD `daily_expenses` (`getExpensesByDate`, `addExpense`, `updateExpense`, `deleteExpense`) serta guard skema multi-akun `user_id` di `lib/features/budget_tracker/data/budget_repository.dart`.
  - Menambahkan state & logika transaksi pengeluaran per `budgetDate`, aturan sesi makan utama vs `Jajan`, kalkulasi ulang `activeMaxPerMeal`, dan status *overbudget* di `lib/features/budget_tracker/providers/budget_provider.dart`.
  - Membuat `AddExpenseScreen` sesuai Design System `AppTheme` (argumen opsional `budgetDate`, 4 state wajib, banner peringatan *overbudget*, dan daftar pengeluaran harian) di `lib/features/budget_tracker/screens/add_expense_screen.dart`.
- **Verifikasi Mahasiswa:** Sudah diuji dan dipahami alurnya (`AddExpenseScreen -> BudgetProvider -> LocalBudgetRepository`): pencatatan offline ke SQLite `daily_expenses` berjalan lancar tanpa internet, sesi makan utama mengurangi saldo & target makan sedangkan sesi `Jajan` hanya mengurangi saldo, kondisi *overbudget* tetap tersimpan dengan banner peringatan & batas Rp0, dan `dart analyze lib/features/budget_tracker` bersih.


## 2026-12-16 | TASK-06 - Riwayat & Rekap Saldo Harian
- **Prompt Asli:** "Baca kembali AGENTS.md, docs/PRD.md, docs/ARCHITECTURE.md, dan docs/TASKS.md bagian Anggota 2 (I Ketut Darmawan Wirakusuma - 2415051021).

Kerjakan HANYA 1 Task terakhir Anggota 2 yaitu TASK-06 — Screen 6: Riwayat & Rekap Saldo Harian pada modul lib/features/budget_tracker/.

Aturan & Spesifikasi Wajib:
1. Arsitektur Berlapis:
   - Lengkapi metode query riwayat gabungan (daily_budgets & daily_expenses) dan penghapusan transaksi berdasarkan id + user_id di BudgetRepository & LocalBudgetRepository (lib/features/budget_tracker/data/budget_repository.dart).
   - Lengkapi state filter tanggal, rekap harian, dan aksi hapus transaksi di BudgetProvider (lib/features/budget_tracker/providers/budget_provider.dart).
   - Buat UI pada lib/features/budget_tracker/screens/budget_history_screen.dart. DILARANG ada import sqflite atau supabase_flutter di dalam *_screen.dart.
2. Logika Bisnis & Rekap Harian:
   - Tampilkan daftar riwayat harian milik user_id aktif yang menggabungkan data anggaran (daily_budgets) dan rincian transaksi (daily_expenses) secara 100% offline.
   - Tampilkan total anggaran, total pengeluaran, sisa saldo, sisa target makan, dan badge status harian yang jelas: 'Hemat' (sisa saldo > 0), 'Pas' (sisa saldo == 0), atau 'Overbudget' (sisa saldo < 0), dengan format Rupiah menggunakan paket intl.
   - Sediakan filter rentang tanggal (Tanggal Mulai dan Tanggal Akhir) dengan validasi ketat: tolak jika Tanggal Mulai > Tanggal Akhir dengan pesan error yang jelas.
   - Sediakan aksi Hapus Transaksi (dengan dialog konfirmasi) pada item pengeluaran yang salah input; setelah dihapus, total pengeluaran, sisa saldo, dan status rekap tanggal tersebut langsung diperbarui otomatis.
3. Kualitas UI (4 State Wajib):
   - Validasi rentang tanggal, state loading saat membaca/menghapus data SQLite, empty state informatif saat belum ada riwayat pada rentang tanggal yang dipilih, dan pesan error ramah pengguna.
4. Batasan Folder & AI-Log:
   - HANYA ubah/buat file di dalam lib/features/budget_tracker/ dan tambahkan catatan log pengerjaan TASK-06 ke dalam docs/ai-log/2415051021_I_Ketut_Darmawan_Wirakusuma.md."
- **Tindakan Agen:**
  - Menambahkan enum `DailyRecapStatus` (`Hemat`, `Pas`, `Overbudget`, `Tanpa Budget`) dan model gabungan `DailyBudgetRecap` di `lib/features/budget_tracker/data/budget_models.dart`.
  - Menambahkan metode `getBudgetHistory` (gabungan `daily_budgets` & `daily_expenses` per `user_id` + filter rentang tanggal) di `lib/features/budget_tracker/data/budget_repository.dart`.
  - Menambahkan state filter tanggal, validasi `Tanggal Mulai <= Tanggal Akhir`, `loadBudgetHistory`, `resetHistoryFilter`, dan `deleteHistoryExpense` yang otomatis memperbarui rekap & saldo aktif di `lib/features/budget_tracker/providers/budget_provider.dart`.
  - Membuat `BudgetHistoryScreen` sesuai Design System `AppTheme` (4 state wajib, filter rentang tanggal, badge status harian, dan dialog konfirmasi hapus transaksi) di `lib/features/budget_tracker/screens/budget_history_screen.dart`.
- **Verifikasi Mahasiswa:** Sudah diuji dan dipahami alurnya (`BudgetHistoryScreen -> BudgetProvider -> LocalBudgetRepository`): rekap gabungan `daily_budgets` & `daily_expenses` menampilkan status `Hemat`/`Pas`/`Overbudget`, filter tanggal terbalik (`Tanggal Mulai > Tanggal Akhir`) ditolak validasi, hapus transaksi dengan konfirmasi langsung memperbarui total pengeluaran & sisa saldo, dan `dart analyze lib/features/budget_tracker` bersih.
