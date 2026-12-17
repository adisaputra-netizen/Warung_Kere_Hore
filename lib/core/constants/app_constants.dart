/// Konstanta domain terpusat dan fungsi utilitas label untuk aplikasi
/// Warung Kere Hore.
class AppConstants {
  const AppConstants._();

  /// Nama resmi aplikasi.
  static const String appName = 'Warung Kere Hore';

  /// Slogan resmi aplikasi.
  static const String appSlogan = 'Dompet Tipis, Perut Tetap Happy!';

  /// Judul tema Design System aplikasi.
  static const String appThemeTitle =
      'Playful Street Food: Modern Affordable Culinary Finder';

  /// Daftar area kos mahasiswa di Singaraja.
  static const List<String> kosAreas = <String>[
    'Banyuning',
    'Penarukan',
    'Kampung Baru',
    'Jinengdalem',
    'Lainnya',
  ];

  /// Daftar kategori menu warung untuk filter berlapis & input menu.
  static const List<String> foodCategories = <String>[
    'Makanan Berat',
    'Lauk/Lalapan',
    'Mie/Kuah',
    'Minuman/Jajanan',
  ];

  /// Daftar jenis bahan makanan utama untuk filter berlapis & validasi Halal.
  static const List<String> foodTypes = <String>[
    'Ayam',
    'Ikan',
    'Babi',
    'Tahu/Tempe',
    'Sayur',
  ];

  /// Daftar pilihan ukuran porsi pada ulasan spesifik anak kos.
  static const List<String> portionSizes = <String>[
    'Porsi Kuli/Banyak',
    'Pas',
    'Sedikit',
  ];

  /// Peran pengguna sesuai kebijakan RLS Supabase.
  static const String roleNgekos = 'ngekos';
  static const String roleMahasiswa = 'MAHASISWA';
  static const String roleKurator = 'kurator';
  static const List<String> userRoles = <String>[roleNgekos, roleKurator];

  /// Status kehalalan warung.
  static const String halalStatusHalal = 'HALAL';
  static const String halalStatusNonHalal = 'NON_HALAL';
  static const List<String> halalStatuses = <String>[
    halalStatusHalal,
    halalStatusNonHalal,
  ];

  /// Status moderasi pengajuan warung.
  static const String warungStatusPending = 'PENDING';
  static const String warungStatusApproved = 'APPROVED';
  static const String warungStatusRejected = 'REJECTED';

  /// Sesi waktu makan harian pada pencatat pengeluaran.
  static const List<String> mealSessions = <String>[
    'Sarapan',
    'Makan Siang',
    'Makan Malam',
    'Jajan',
  ];

  /// Batas nilai skor ulasan anak kos.
  static const int minRatingScore = 1;
  static const int maxRatingScore = 10;

  /// Mengonversi skor ulasan (1-10) menjadi label rasa otomatis.
  static String getRatingLabel(int score) => _mapScoreToLabel(score);
}

/// Fungsi helper untuk memetakan skor `1-10` ke label rasa anak kos:
/// - `9-10`: `'Enak'`
/// - `6-8`: `'Lumayan'`
/// - `3-5`: `'Kurang Enak'`
/// - `1-2`: `'Busuk'`
String getRatingLabel(int score) => _mapScoreToLabel(score);

String _mapScoreToLabel(int score) {
  if (score < AppConstants.minRatingScore ||
      score > AppConstants.maxRatingScore) {
    throw ArgumentError.value(
      score,
      'score',
      'Skor ulasan wajib berada di antara 1 sampai 10.',
    );
  }

  if (score >= 9) {
    return 'Enak';
  }
  if (score >= 6) {
    return 'Lumayan';
  }
  if (score >= 3) {
    return 'Kurang Enak';
  }
  return 'Busuk';
}
