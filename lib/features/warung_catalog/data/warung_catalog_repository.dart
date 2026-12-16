import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';

/// Exception khusus modul katalog warung agar pesan error ke pengguna tetap ramah.
class WarungCatalogException implements Exception {
  const WarungCatalogException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Model item menu yang dimiliki oleh sebuah warung (`warung_menus`).
class WarungMenuItem {
  const WarungMenuItem({
    required this.id,
    required this.warungId,
    required this.menuName,
    required this.price,
    required this.category,
    required this.foodType,
  });

  final String id;
  final String warungId;
  final String menuName;
  final int price;
  final String category;
  final String foodType;

  factory WarungMenuItem.fromJson(Map<String, dynamic> json) {
    return WarungMenuItem(
      id: (json['id'] ?? '').toString(),
      warungId: (json['warung_id'] ?? '').toString(),
      menuName: (json['menu_name'] ?? '').toString(),
      price: _parseInt(json['price']),
      category: (json['category'] ?? '').toString(),
      foodType: (json['food_type'] ?? '').toString(),
    );
  }
}

/// Model warung pada katalog publik (`warungs` + relasi `warung_menus` & ringkasan `reviews`).
class WarungCatalogItem {
  const WarungCatalogItem({
    required this.id,
    required this.submittedBy,
    required this.name,
    required this.halalStatus,
    required this.priceMin,
    required this.priceMax,
    required this.addressLandmark,
    this.latitude,
    this.longitude,
    this.photoUrl,
    required this.status,
    this.createdAt,
    this.menus = const <WarungMenuItem>[],
    this.averageScore,
    this.reviewCount = 0,
    this.dominantPortion,
  });

  final String id;
  final String submittedBy;
  final String name;
  final String halalStatus;
  final int priceMin;
  final int priceMax;
  final String addressLandmark;
  final double? latitude;
  final double? longitude;
  final String? photoUrl;
  final String status;
  final DateTime? createdAt;
  final List<WarungMenuItem> menus;
  final double? averageScore;
  final int reviewCount;
  final String? dominantPortion;

  /// Bernilai `true` jika status kehalalan warung adalah `HALAL`.
  bool get isHalal => halalStatus == AppConstants.halalStatusHalal;

  /// Bernilai `true` jika warung sudah terverifikasi Kurator (`APPROVED`).
  bool get isApproved => status == AppConstants.warungStatusApproved;

  /// Label rasa otomatis dari rata-rata skor (1-10) bila sudah ada ulasan.
  String? get averageTasteLabel {
    final avg = averageScore;
    if (avg == null || reviewCount == 0) {
      return null;
    }
    final roundedScore = avg.round().clamp(
      AppConstants.minRatingScore,
      AppConstants.maxRatingScore,
    );
    return AppConstants.getRatingLabel(roundedScore);
  }

  factory WarungCatalogItem.fromJson(Map<String, dynamic> json) {
    final rawMenus = json['warung_menus'];
    final parsedMenus = rawMenus is List
        ? rawMenus
              .whereType<Map<String, dynamic>>()
              .map(WarungMenuItem.fromJson)
              .toList(growable: false)
        : const <WarungMenuItem>[];

    final rawReviews = json['reviews'];
    double? avgScore;
    int totalReviews = 0;
    String? topPortion;

    if (rawReviews is List && rawReviews.isNotEmpty) {
      final validReviews = rawReviews.whereType<Map<String, dynamic>>().toList();
      totalReviews = validReviews.length;

      if (totalReviews > 0) {
        var scoreSum = 0;
        final portionCounts = <String, int>{};

        for (final review in validReviews) {
          scoreSum += _parseInt(review['score']);
          final portion = (review['portion_size'] ?? '').toString().trim();
          if (portion.isNotEmpty) {
            portionCounts[portion] = (portionCounts[portion] ?? 0) + 1;
          }
        }

        avgScore = scoreSum / totalReviews;

        if (portionCounts.isNotEmpty) {
          topPortion = portionCounts.entries
              .reduce((a, b) => a.value >= b.value ? a : b)
              .key;
        }
      }
    }

    final rawPhoto = (json['photo_url'] ?? '').toString().trim();

    return WarungCatalogItem(
      id: (json['id'] ?? '').toString(),
      submittedBy: (json['submitted_by'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      halalStatus: (json['halal_status'] ?? AppConstants.halalStatusHalal)
          .toString(),
      priceMin: _parseInt(json['price_min']),
      priceMax: _parseInt(json['price_max']),
      addressLandmark: (json['address_landmark'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      photoUrl: rawPhoto.isEmpty ? null : rawPhoto,
      status: (json['status'] ?? AppConstants.warungStatusPending).toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      menus: parsedMenus,
      averageScore: avgScore,
      reviewCount: totalReviews,
      dominantPortion: topPortion,
    );
  }
}

/// Kontrak abstrak Repository katalog warung agar mudah diuji dengan fake repository.
abstract interface class WarungCatalogRepository {
  /// Mengambil daftar seluruh warung publik yang berstatus `APPROVED`.
  Future<List<WarungCatalogItem>> fetchApprovedWarungs();
}

/// Implementasi konkret [WarungCatalogRepository] yang berkomunikasi dengan Supabase.
class SupabaseWarungCatalogRepository implements WarungCatalogRepository {
  SupabaseWarungCatalogRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  static const String _catalogSelectQuery = '''
    id,
    submitted_by,
    name,
    halal_status,
    price_min,
    price_max,
    address_landmark,
    latitude,
    longitude,
    photo_url,
    status,
    created_at,
    warung_menus (
      id,
      warung_id,
      menu_name,
      price,
      category,
      food_type
    ),
    reviews (
      score,
      portion_size
    )
  ''';

  @override
  Future<List<WarungCatalogItem>> fetchApprovedWarungs() async {
    try {
      final response = await _supabase
          .from('warungs')
          .select(_catalogSelectQuery)
          .eq('status', AppConstants.warungStatusApproved)
          .order('created_at', ascending: false);

      final rows = (response as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WarungCatalogItem.fromJson)
          // Filter defensif tambahan di sisi aplikasi (selain RLS Supabase).
          .where((warung) => warung.isApproved)
          .toList(growable: false);

      return rows;
    } on SocketException {
      throw const WarungCatalogException(
        'Koneksi internet terputus. Periksa Wi-Fi atau data seluler lalu coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw WarungCatalogException(
        'Gagal mengambil data warung dari server (${error.message}).',
      );
    } catch (_) {
      throw const WarungCatalogException(
        'Terjadi kendala saat memuat katalog warung. Silakan coba lagi.',
      );
    }
  }
}

int _parseInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double? _parseDouble(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}
