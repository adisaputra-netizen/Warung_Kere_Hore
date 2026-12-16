# Input Ide & Diskusi Awal Proyek UAS (`docs/input/ide.md`)

- **Nama Aplikasi:** Warung Kere Hore (`warung_kere_hore`)
- **Mata Kuliah:** Pengembangan Aplikasi Mobile — Teknik Informatika Undiksha
- **Wilayah Studi Kasus:** Kawasan Kos Mahasiswa Singaraja, Bali (Banyuning, Penarukan, Kampung Baru, Jinengdalem, Kampus Tengah, dan sekitarnya)

---

## 1. Masalah Nyata yang Ingin Diselesaikan
Mahasiswa kos di Singaraja menghadapi 4 kendala harian saat mencari makan:
1. **Anggaran makan harian ketat:** Uang saku harian (mis. Rp20.000 untuk 2x makan) sering habis lebih cepat karena tidak ada pencatat pengeluaran harian offline yang langsung terhubung dengan rekomendasi harga warung.
2. **Keraguan status Halal vs Non-Halal:** Banyak warung rumahan Halal dan Non-Halal (berlauk Babi) berdekatan di gang kos tanpa papan penanda jelas.
3. **Rating umum kurang relevan bagi anak kos:** Rating bintang 1–5 tidak menunjukkan secara jujur apakah rasa makanan layak (*Enak* s.d. *Busuk*) dan apakah porsinya mengenyangkan (*Porsi Kuli/Banyak*, *Pas*, *Sedikit*).
4. **Warung tersembunyi di gang & sinyal tidak stabil:** Lokasi warung murah sering lebih mudah dicari memakai patokan kos/gang, dan sinyal di dalam kos/gang sering hilang saat mencatat pengeluaran atau mendaftarkan warung baru.

---

## 2. Pengguna Sasaran & Peran
1. **Mahasiswa (`MAHASISWA`):** Mengatur profil & kawasan kos, menghitung batas makan harian (*Smart Budget Matcher*) & mencatat pengeluaran offline (SQLite), mencari warung terverifikasi dengan filter ketat (Halal/Non-Halal, harga, kategori, bahan), mengajukan warung baru (online/draft offline), dan menulis maksimal 1 ulasan per warung.
2. **Kurator (`KURATOR`):** Memverifikasi pengajuan warung berstatus `PENDING` melalui Dashboard Moderasi (dilindungi Supabase RLS) untuk memastikan kebenaran label Halal/Non-Halal, kewajaran harga, dan patokan alamat sebelum menyetujui (`APPROVED`) atau menolak (`REJECTED`).

---

## 3. Pertanyaan Klarifikasi & Keputusan Tim (Alur Worksheet 11b)
1. **Apakah 1 mahasiswa boleh memberi banyak ulasan pada warung yang sama?**
   - *Keputusan:* Tidak boleh. Dikunci dengan `UNIQUE(warung_id, user_id)` agar bebas spam; pengguna hanya dapat memperbarui ulasannya sendiri.
2. **Apakah warung yang baru diajukan mahasiswa langsung tampil ke semua pengguna?**
   - *Keputusan:* Tidak. Status awal wajib `PENDING` dan disembunyikan dari katalog publik lewat kebijakan Supabase RLS hingga diverifikasi `APPROVED` oleh Kurator.
3. **Bagaimana jika sinyal GPS mati atau izin lokasi ditolak saat mendaftarkan warung?**
   - *Keputusan:* Proses tetap berjalan dengan koordinat `null`, namun pengaju **wajib** mengisi patokan alamat kos/gang secara manual (`address_landmark`).
4. **Bagaimana jika sinyal internet mati saat mencatat pengeluaran atau mengajukan warung?**
   - *Keputusan:* Pencatat pengeluaran berjalan 100% lokal di SQLite, sedangkan pengajuan warung disimpan sebagai draft lokal SQLite (`offline_warung_drafts`) dan dapat disinkronkan saat kembali online.
5. **Bagaimana mencegah salah label Halal pada warung berlauk Babi?**
   - *Keputusan:* Jika menu/jenis bahan mengandung `Babi`, sistem otomatis mengunci status warung menjadi `NON_HALAL` dan tetap diverifikasi ulang oleh Kurator.

---

## 4. Batasan Ruang Lingkup (*Out of Scope*)
- Aplikasi **bukan** platform pemesanan/pengantaran makanan online (tidak ada keranjang belanja, *payment gateway*, maupun *live tracking* kurir).
- Aplikasi tidak menggunakan SDK peta interaktif berbayar (Google Maps Billing); lokasi menggunakan koordinat GPS (`geolocator`) dan patokan alamat kos/gang.
- Aplikasi tidak menyediakan fitur chat *real-time* antara mahasiswa dan pemilik warung.
