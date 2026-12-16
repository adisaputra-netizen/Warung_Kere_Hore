import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import 'data/warung_catalog_repository.dart';
import 'providers/warung_catalog_provider.dart';
import 'screens/warung_home_screen.dart';

/// Entry point preview khusus Anggota 3 (`lib/features/warung_catalog/`)
/// agar tampilan Screen 7 & Screen 8 dapat diuji di Chrome / Android Emulator
/// tanpa mengubah `lib/main.dart`.
///
/// - Jika dijalankan dengan `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`,
///   otomatis memuat data asli dari Supabase.
/// - Jika dijalankan tanpa `--dart-define`, otomatis memakai data contoh lokal
///   Singaraja melalui fake repository.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  late final WarungCatalogRepository repository;

  if (EnvConfig.isConfigured) {
    EnvConfig.validate();
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabaseAnonKey,
    );
    repository = SupabaseWarungCatalogRepository();
  } else {
    repository = _PreviewWarungCatalogRepository();
  }

  runApp(_WarungCatalogPreviewApp(repository: repository));
}

class _WarungCatalogPreviewApp extends StatelessWidget {
  const _WarungCatalogPreviewApp({required this.repository});

  final WarungCatalogRepository repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<WarungCatalogProvider>(
      create: (_) => WarungCatalogProvider(repository: repository),
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const WarungHomeScreen(
          // Contoh batas Smart Budget Matcher (Rp12.000/porsi) untuk simulasi preview UI.
          activeMaxPerMeal: 12000,
        ),
      ),
    );
  }
}

/// Fake repository lokal khusus preview UI saat `--dart-define` belum diisi.
class _PreviewWarungCatalogRepository implements WarungCatalogRepository {
  static final List<WarungCatalogItem> _sampleWarungs = <WarungCatalogItem>[
    const WarungCatalogItem(
      id: 'preview-1',
      submittedBy: 'user-1',
      name: 'Warung Lalapan Bu Sari',
      halalStatus: AppConstants.halalStatusHalal,
      priceMin: 10000,
      priceMax: 16000,
      addressLandmark: 'Gang depan Kos Putri Ayu, 50m dari Kampus Tengah',
      status: AppConstants.warungStatusApproved,
      averageScore: 9.2,
      reviewCount: 14,
      dominantPortion: 'Porsi Kuli/Banyak',
      menus: <WarungMenuItem>[
        WarungMenuItem(
          id: 'm1',
          warungId: 'preview-1',
          menuName: 'Nasi Ayam Geprek + Es Teh',
          price: 12000,
          category: 'Lauk/Lalapan',
          foodType: 'Ayam',
        ),
        WarungMenuItem(
          id: 'm2',
          warungId: 'preview-1',
          menuName: 'Nasi Tahu Tempe Penyet',
          price: 10000,
          category: 'Makanan Berat',
          foodType: 'Tahu/Tempe',
        ),
      ],
    ),
    const WarungCatalogItem(
      id: 'preview-2',
      submittedBy: 'user-2',
      name: 'Warung Babi Guling & Lawar Pak Made',
      halalStatus: AppConstants.halalStatusNonHalal,
      priceMin: 15000,
      priceMax: 25000,
      addressLandmark: 'Sebelah timur Perempatan Banyuning, dekat Indomaret',
      status: AppConstants.warungStatusApproved,
      averageScore: 8.5,
      reviewCount: 9,
      dominantPortion: 'Pas',
      menus: <WarungMenuItem>[
        WarungMenuItem(
          id: 'm3',
          warungId: 'preview-2',
          menuName: 'Nasi Lawar Babi Spesial',
          price: 15000,
          category: 'Makanan Berat',
          foodType: 'Babi',
        ),
      ],
    ),
    const WarungCatalogItem(
      id: 'preview-3',
      submittedBy: 'user-3',
      name: 'Warung Sayur & Ikan Pindang Ibu Komang',
      halalStatus: AppConstants.halalStatusHalal,
      priceMin: 8000,
      priceMax: 13000,
      addressLandmark: 'Gang Melati Kampung Baru, 30m sebelah utara Masjid',
      status: AppConstants.warungStatusApproved,
      averageScore: 7.8,
      reviewCount: 6,
      dominantPortion: 'Porsi Kuli/Banyak',
      menus: <WarungMenuItem>[
        WarungMenuItem(
          id: 'm4',
          warungId: 'preview-3',
          menuName: 'Nasi Campur Ikan Pindang + Sayur Urab',
          price: 10000,
          category: 'Makanan Berat',
          foodType: 'Ikan',
        ),
        WarungMenuItem(
          id: 'm5',
          warungId: 'preview-3',
          menuName: 'Nasi Sayur Plecing + Tempe',
          price: 8000,
          category: 'Makanan Berat',
          foodType: 'Sayur',
        ),
      ],
    ),
    const WarungCatalogItem(
      id: 'preview-4',
      submittedBy: 'user-4',
      name: 'Mie Kuah & Jajanan Jinengdalem',
      halalStatus: AppConstants.halalStatusHalal,
      priceMin: 7000,
      priceMax: 12000,
      addressLandmark: 'Depan gerbang Kos Graha Jinengdalem',
      status: AppConstants.warungStatusApproved,
      averageScore: null,
      reviewCount: 0,
      menus: <WarungMenuItem>[
        WarungMenuItem(
          id: 'm6',
          warungId: 'preview-4',
          menuName: 'Mie Kuah Ayam Sayur',
          price: 10000,
          category: 'Mie/Kuah',
          foodType: 'Ayam',
        ),
        WarungMenuItem(
          id: 'm7',
          warungId: 'preview-4',
          menuName: 'Es Jeruk Segar',
          price: 7000,
          category: 'Minuman/Jajanan',
          foodType: 'Sayur',
        ),
      ],
    ),
    // Contoh warung PENDING untuk membuktikan tidak pernah tampil di katalog publik.
    const WarungCatalogItem(
      id: 'preview-pending',
      submittedBy: 'user-5',
      name: 'Warung Pending (Tidak Boleh Tampil)',
      halalStatus: AppConstants.halalStatusHalal,
      priceMin: 9000,
      priceMax: 11000,
      addressLandmark: 'Penarukan',
      status: AppConstants.warungStatusPending,
    ),
  ];

  @override
  Future<List<WarungCatalogItem>> fetchApprovedWarungs({
    WarungFilterCriteria? filter,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _sampleWarungs.where((warung) {
      if (!warung.isApproved) {
        return false;
      }
      if (filter != null && filter.hasAnyFilter) {
        return filter.matches(warung);
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Future<WarungCatalogItem?> fetchWarungDetailById(String warungId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final warung in _sampleWarungs) {
      if (warung.id == warungId && warung.isApproved) {
        return warung;
      }
    }
    return null;
  }
}
