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
      menuName: (json['menu_name'] ?? json['name'] ?? '').toString(),
      price: _parseInt(json['price']),
      category: (json['category'] ?? '').toString(),
      foodType: (json['food_type'] ?? json['type'] ?? '').toString(),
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
    this.kosArea,
    this.latitude,
    this.longitude,
    this.photoUrl,
    this.priceListPhotoUrl,
    this.curatorNote,
    required this.status,
    this.createdAt,
    this.menus = const <WarungMenuItem>[],
    this.averageScore,
    this.reviewCount = 0,
    this.dominantPortion,
    this.portionBreakdown = const <String, int>{},
  });

  final String id;
  final String submittedBy;
  final String name;
  final String halalStatus;
  final int priceMin;
  final int priceMax;
  final String addressLandmark;
  final String? kosArea;
  final double? latitude;
  final double? longitude;
  final String? photoUrl;
  final String? priceListPhotoUrl;
  final String? curatorNote;
  final String status;
  final DateTime? createdAt;
  final List<WarungMenuItem> menus;
  final double? averageScore;
  final int reviewCount;
  final String? dominantPortion;
  final Map<String, int> portionBreakdown;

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
    final portionCounts = <String, int>{};

    if (rawReviews is List && rawReviews.isNotEmpty) {
      final validReviews = rawReviews.whereType<Map<String, dynamic>>().toList();
      totalReviews = validReviews.length;

      if (totalReviews > 0) {
        var scoreSum = 0;

        for (final review in validReviews) {
          final rawScore =
              review['score'] ??
              review['rating'] ??
              review['rating_score'] ??
              review['taste_score'];
          scoreSum += _parseInt(rawScore);

          final portion =
              (review['portion_size'] ?? review['portion'] ?? '')
                  .toString()
                  .trim();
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

    final rawFoodPhoto =
        (json['food_photo_url'] ?? json['photo_url'] ?? '').toString().trim();
    final rawPriceListPhoto =
        (json['price_list_photo_url'] ?? '').toString().trim();
    final rawKosArea = (json['kos_area'] ?? '').toString().trim();
    final rawLandmark =
        (json['address_note'] ?? json['address_landmark'] ?? '')
            .toString()
            .trim();
    final rawCuratorNote = (json['curator_note'] ?? '').toString().trim();

    // Dukung kolom boolean `is_halal` (skema aktif Supabase) maupun `halal_status`.
    final String resolvedHalalStatus;
    if (json['is_halal'] is bool) {
      resolvedHalalStatus = (json['is_halal'] as bool)
          ? AppConstants.halalStatusHalal
          : AppConstants.halalStatusNonHalal;
    } else {
      resolvedHalalStatus =
          (json['halal_status'] ?? AppConstants.halalStatusHalal).toString();
    }

    // Hitung otomatis `price_min` & `price_max` dari `warung_menus` bila kolom
    // harga tidak tersedia langsung pada tabel `warungs`.
    var resolvedPriceMin = _parseInt(json['price_min']);
    var resolvedPriceMax = _parseInt(json['price_max']);
    final menuPrices = parsedMenus
        .map((menu) => menu.price)
        .where((price) => price > 0)
        .toList(growable: false);
    if (menuPrices.isNotEmpty) {
      if (resolvedPriceMin <= 0) {
        resolvedPriceMin = menuPrices.reduce((a, b) => a < b ? a : b);
      }
      if (resolvedPriceMax <= 0) {
        resolvedPriceMax = menuPrices.reduce((a, b) => a > b ? a : b);
      }
    }

    return WarungCatalogItem(
      id: (json['id'] ?? '').toString(),
      submittedBy: (json['submitted_by'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      halalStatus: resolvedHalalStatus,
      priceMin: resolvedPriceMin,
      priceMax: resolvedPriceMax,
      addressLandmark: rawLandmark,
      kosArea: rawKosArea.isEmpty ? null : rawKosArea,
      latitude: _parseDouble(json['lat'] ?? json['latitude']),
      longitude: _parseDouble(json['lng'] ?? json['longitude']),
      photoUrl: rawFoodPhoto.isEmpty ? null : rawFoodPhoto,
      priceListPhotoUrl: rawPriceListPhoto.isEmpty ? null : rawPriceListPhoto,
      curatorNote: rawCuratorNote.isEmpty ? null : rawCuratorNote,
      status: (json['status'] ?? AppConstants.warungStatusPending).toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      menus: parsedMenus,
      averageScore: avgScore,
      reviewCount: totalReviews,
      dominantPortion: topPortion,
      portionBreakdown: Map<String, int>.unmodifiable(portionCounts),
    );
  }
}

/// Model kriteria penyaringan berlapis untuk Screen 8 (`TASK-08`).
class WarungFilterCriteria {
  const WarungFilterCriteria({
    this.halalStatus,
    this.minPrice,
    this.maxPrice,
    this.categories = const <String>{},
    this.foodTypes = const <String>{},
  });

  /// `null` berarti Semua; `'HALAL'` atau `'NON_HALAL'` untuk filter ketat.
  final String? halalStatus;

  /// Batas bawah harga warung (Rp), opsional.
  final int? minPrice;

  /// Batas atas harga warung (Rp), opsional.
  final int? maxPrice;

  /// Daftar kategori menu yang dipilih (`AppConstants.foodCategories`).
  final Set<String> categories;

  /// Daftar jenis bahan utama yang dipilih (`AppConstants.foodTypes`).
  final Set<String> foodTypes;

  static const WarungFilterCriteria empty = WarungFilterCriteria();

  /// Bernilai `true` apabila setidaknya satu filter sedang aktif.
  bool get hasAnyFilter =>
      halalStatus != null ||
      minPrice != null ||
      maxPrice != null ||
      categories.isNotEmpty ||
      foodTypes.isNotEmpty;

  /// Jumlah kategori filter yang sedang aktif (untuk badge indikator di UI).
  int get activeFilterCount {
    var count = 0;
    if (halalStatus != null) {
      count++;
    }
    if (minPrice != null || maxPrice != null) {
      count++;
    }
    if (categories.isNotEmpty) {
      count++;
    }
    if (foodTypes.isNotEmpty) {
      count++;
    }
    return count;
  }

  /// Memeriksa apakah sebuah [warung] lolos seluruh kriteria filter berlapis.
  bool matches(WarungCatalogItem warung) {
    if (!warung.isApproved) {
      return false;
    }

    // 1. Filter status Halal / Non-Halal.
    if (halalStatus != null && warung.halalStatus != halalStatus) {
      return false;
    }

    // 2. Filter rentang harga (irisan rentang harga warung dengan rentang target).
    if (minPrice != null && warung.priceMax < minPrice!) {
      return false;
    }
    if (maxPrice != null && warung.priceMin > maxPrice!) {
      return false;
    }

    // 3. Filter kategori menu & jenis bahan utama pada daftar menu warung.
    if (categories.isNotEmpty || foodTypes.isNotEmpty) {
      if (warung.menus.isEmpty) {
        return false;
      }

      if (categories.isNotEmpty) {
        final hasMatchingCategory = warung.menus.any(
          (menu) => categories.contains(menu.category),
        );
        if (!hasMatchingCategory) {
          return false;
        }
      }

      if (foodTypes.isNotEmpty) {
        final hasMatchingFoodType = warung.menus.any(
          (menu) => foodTypes.contains(menu.foodType),
        );
        if (!hasMatchingFoodType) {
          return false;
        }
      }

      // Pastikan jika keduanya dipilih, minimal ada 1 menu yang memenuhi
      // kategori & bahan sekaligus (mencegah hasil palsu antar menu berbeda).
      if (categories.isNotEmpty && foodTypes.isNotEmpty) {
        final hasStrictMenuMatch = warung.menus.any(
          (menu) =>
              categories.contains(menu.category) &&
              foodTypes.contains(menu.foodType),
        );
        if (!hasStrictMenuMatch) {
          return false;
        }
      }
    }

    return true;
  }

  WarungFilterCriteria copyWith({
    String? halalStatus,
    bool clearHalalStatus = false,
    int? minPrice,
    bool clearMinPrice = false,
    int? maxPrice,
    bool clearMaxPrice = false,
    Set<String>? categories,
    Set<String>? foodTypes,
  }) {
    return WarungFilterCriteria(
      halalStatus: clearHalalStatus ? null : (halalStatus ?? this.halalStatus),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      categories: categories ?? this.categories,
      foodTypes: foodTypes ?? this.foodTypes,
    );
  }
}

/// Kontrak abstrak Repository katalog warung agar mudah diuji dengan fake repository.
abstract interface class WarungCatalogRepository {
  /// Mengambil daftar seluruh warung publik yang berstatus `APPROVED`.
  ///
  /// Jika [filter] diberikan, repository menerapkan penyaringan berlapis
  /// (`halal_status`, rentang harga, kategori menu, dan jenis bahan utama).
  Future<List<WarungCatalogItem>> fetchApprovedWarungs({
    WarungFilterCriteria? filter,
  });

  /// Mengambil detail satu warung `APPROVED` beserta daftar menu & ringkasan ulasan.
  ///
  /// Mengembalikan `null` bila warung tidak ditemukan atau belum berstatus `APPROVED`.
  Future<WarungCatalogItem?> fetchWarungDetailById(String warungId);
}

/// Implementasi konkret [WarungCatalogRepository] yang berkomunikasi dengan Supabase.
class SupabaseWarungCatalogRepository implements WarungCatalogRepository {
  SupabaseWarungCatalogRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  static const String _catalogSelectQuery = '''
    *,
    warung_menus (*),
    reviews (*)
  ''';

  @override
  Future<List<WarungCatalogItem>> fetchApprovedWarungs({
    WarungFilterCriteria? filter,
  }) async {
    try {
      var query = _supabase
          .from('warungs')
          .select(_catalogSelectQuery)
          .eq('status', AppConstants.warungStatusApproved);

      if (filter != null && filter.halalStatus != null) {
        query = query.eq(
          'is_halal',
          filter.halalStatus == AppConstants.halalStatusHalal,
        );
      }

      final response = await query.order('created_at', ascending: false);

      final rows = (response as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WarungCatalogItem.fromJson)
          // Filter defensif tambahan di sisi aplikasi (selain RLS & query Supabase).
          .where((warung) {
            if (!warung.isApproved) {
              return false;
            }
            if (filter != null && filter.hasAnyFilter) {
              return filter.matches(warung);
            }
            return true;
          })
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

  @override
  Future<WarungCatalogItem?> fetchWarungDetailById(String warungId) async {
    final trimmedId = warungId.trim();
    if (trimmedId.isEmpty) {
      throw const WarungCatalogException('ID warung tidak valid.');
    }

    try {
      final response = await _supabase
          .from('warungs')
          .select(_catalogSelectQuery)
          .eq('id', trimmedId)
          .eq('status', AppConstants.warungStatusApproved)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      final item = WarungCatalogItem.fromJson(response);
      return item.isApproved ? item : null;
    } on SocketException {
      throw const WarungCatalogException(
        'Koneksi internet terputus. Periksa Wi-Fi atau data seluler lalu coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw WarungCatalogException(
        'Gagal memuat detail warung dari server (${error.message}).',
      );
    } catch (_) {
      throw const WarungCatalogException(
        'Terjadi kendala saat memuat detail warung. Silakan coba lagi.',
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
