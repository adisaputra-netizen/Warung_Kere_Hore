import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../data/warung_catalog_repository.dart';
import '../providers/warung_catalog_provider.dart';

/// Screen 9 (`TASK-09`): Detail Warung, Daftar Menu, & Rata-rata Rating Anak Kos.
///
/// Mematuhi pola `Screen -> Provider -> Repository` tanpa mengakses Supabase
/// atau SQLite secara langsung, serta menerapkan penuh Design System [AppTheme].
class WarungDetailScreen extends StatefulWidget {
  const WarungDetailScreen({
    super.key,
    required this.warungId,
    this.initialWarung,
    this.onOpenReviews,
    this.onWriteReview,
  });

  /// ID warung `APPROVED` yang akan dimuat detailnya.
  final String warungId;

  /// Data awal opsional dari Beranda agar tampilan cepat muncul sambil menyegarkan server.
  final WarungCatalogItem? initialWarung;

  /// Callback menuju Screen 14 (Daftar Ulasan Warung) milik Anggota 5.
  final void Function(String warungId, String warungName)? onOpenReviews;

  /// Callback menuju Screen 13 (Form Tulis Review) milik Anggota 5.
  final void Function(String warungId, String warungName)? onWriteReview;

  @override
  State<WarungDetailScreen> createState() => _WarungDetailScreenState();
}

class _WarungDetailScreenState extends State<WarungDetailScreen> {
  final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<WarungCatalogProvider>().loadWarungDetail(
        widget.warungId,
        initialWarung: widget.initialWarung,
      );
    });
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  String _formatPriceRange(WarungCatalogItem warung) {
    if (warung.priceMin <= 0 && warung.priceMax <= 0) {
      return 'Harga belum tercantum';
    }
    if (warung.priceMin == warung.priceMax) {
      return _formatRupiah(warung.priceMin);
    }
    return '${_formatRupiah(warung.priceMin)} - ${_formatRupiah(warung.priceMax)}';
  }

  Future<void> _handleCopyCoordinates(double lat, double lng) async {
    final text = '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Koordinat GPS ($text) berhasil disalin.')),
    );
  }

  void _handleOpenReviews(WarungCatalogItem warung) {
    if (widget.onOpenReviews != null) {
      widget.onOpenReviews!(warung.id, warung.name);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Navigasi ke Daftar Ulasan "${warung.name}" (/warung-reviews) akan terhubung pada integrasi TASK-14.',
        ),
      ),
    );
  }

  void _handleWriteReview(WarungCatalogItem warung) {
    if (widget.onWriteReview != null) {
      widget.onWriteReview!(warung.id, warung.name);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Navigasi ke Tulis Review "${warung.name}" (/write-review) akan terhubung pada integrasi TASK-13.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WarungCatalogProvider>();
    final warung = provider.selectedWarung;

    return Scaffold(
      appBar: AppBar(
        title: Text(warung?.name ?? 'Detail Warung'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Muat Ulang Detail',
            onPressed: provider.isLoadingDetail
                ? null
                : () => provider.loadWarungDetail(
                    widget.warungId,
                    initialWarung: warung,
                  ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(context, provider, warung),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WarungCatalogProvider provider,
    WarungCatalogItem? warung,
  ) {
    // 1. State Loading awal (belum ada data detail untuk ditampilkan).
    if (provider.isLoadingDetail && warung == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Memuat detail warung, menu, dan ulasan...',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // 2. State Error / Validasi warungId gagal / Warung tidak ditemukan.
    if (warung == null) {
      return _buildErrorOrNotFoundState(context, provider);
    }

    // 3. Data State lengkap dengan RefreshIndicator.
    return RefreshIndicator(
      color: AppTheme.primaryColor,
      backgroundColor: AppTheme.cardColor,
      onRefresh: () => provider.loadWarungDetail(
        widget.warungId,
        initialWarung: warung,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: <Widget>[
          if (provider.isLoadingDetail) ...<Widget>[
            const LinearProgressIndicator(
              color: AppTheme.primaryColor,
              backgroundColor: AppTheme.cardColor,
            ),
            const SizedBox(height: 12),
          ],
          if (provider.detailErrorMessage != null) ...<Widget>[
            _buildInlineErrorBanner(context, provider, warung),
            const SizedBox(height: 12),
          ],
          _buildHeroPhotoCard(context, warung),
          const SizedBox(height: 12),
          _buildMainInfoCard(context, warung),
          const SizedBox(height: 12),
          _buildLocationCard(context, warung),
          const SizedBox(height: 12),
          _buildRatingSummaryCard(context, warung),
          const SizedBox(height: 12),
          _buildMenuSectionCard(context, warung),
          if (warung.priceListPhotoUrl != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildPriceListPhotoCard(context, warung.priceListPhotoUrl!),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorOrNotFoundState(
    BuildContext context,
    WarungCatalogProvider provider,
  ) {
    final theme = Theme.of(context);
    final isInvalidId = widget.warungId.trim().isEmpty;
    final canRetry = !isInvalidId && !provider.isDetailNotFound;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  isInvalidId || provider.isDetailNotFound
                      ? Icons.store_mall_directory_outlined
                      : Icons.wifi_off_rounded,
                  size: 56,
                  color: AppTheme.secondaryColor,
                ),
                const SizedBox(height: 16),
                Text(
                  isInvalidId
                      ? 'ID Warung Tidak Valid'
                      : (provider.isDetailNotFound
                            ? 'Warung Tidak Ditemukan'
                            : 'Gagal Memuat Detail Warung'),
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  provider.detailErrorMessage ??
                      'Data detail warung tidak dapat dimuat saat ini.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.textPrimaryColor,
                      ),
                      label: Text(
                        'Kembali',
                        style: theme.textTheme.labelLarge,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        side: BorderSide(
                          color: AppTheme.textPrimaryColor.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.defaultRadius,
                          ),
                        ),
                      ),
                    ),
                    if (canRetry)
                      ElevatedButton.icon(
                        onPressed: () => provider.loadWarungDetail(
                          widget.warungId,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInlineErrorBanner(
    BuildContext context,
    WarungCatalogProvider provider,
    WarungCatalogItem warung,
  ) {
    final theme = Theme.of(context);
    return Card(
      color: AppTheme.secondaryColor.withValues(alpha: 0.1),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.error_outline_rounded,
              color: AppTheme.secondaryColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                provider.detailErrorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton(
              onPressed: provider.isLoadingDetail
                  ? null
                  : () => provider.loadWarungDetail(
                      widget.warungId,
                      initialWarung: warung,
                    ),
              child: Text(
                'Coba Lagi',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroPhotoCard(BuildContext context, WarungCatalogItem warung) {
    final theme = Theme.of(context);
    final badgeColor = warung.isHalal
        ? AppTheme.accentColor
        : AppTheme.secondaryColor;
    final badgeLabel = warung.isHalal ? 'HALAL' : 'NON-HALAL';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          SizedBox(
            height: 200,
            width: double.infinity,
            child: warung.photoUrl != null
                ? Image.network(
                    warung.photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _buildPhotoPlaceholder(theme),
                    loadingBuilder: (
                      BuildContext context,
                      Widget child,
                      ImageChunkEvent? loadingProgress,
                    ) {
                      if (loadingProgress == null) {
                        return child;
                      }
                      return Container(
                        color: AppTheme.backgroundColor,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(
                          color: AppTheme.primaryColor,
                        ),
                      );
                    },
                  )
                : _buildPhotoPlaceholder(theme),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    warung.isHalal
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    size: 16,
                    color: AppTheme.cardColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    badgeLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppTheme.cardColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.cardColor.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: AppTheme.accentColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Terverifikasi',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPlaceholder(ThemeData theme) {
    return Container(
      color: AppTheme.backgroundColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.restaurant_rounded,
            size: 48,
            color: AppTheme.primaryColor.withValues(alpha: 0.78),
          ),
          const SizedBox(height: 8),
          Text(
            'Foto warung belum tersedia',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainInfoCard(BuildContext context, WarungCatalogItem warung) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(warung.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.payments_outlined,
                  size: 20,
                  color: AppTheme.accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatPriceRange(warung),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppTheme.accentColor,
                    ),
                  ),
                ),
              ],
            ),
            if (warung.curatorNote != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: AppTheme.accentColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Catatan Kurator',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppTheme.accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            warung.curatorNote!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context, WarungCatalogItem warung) {
    final theme = Theme.of(context);
    final hasGps = warung.latitude != null && warung.longitude != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.location_on_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Lokasi & Patokan Kos', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            if (warung.kosArea != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Text(
                  'Kawasan: ${warung.kosArea}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              warung.addressLandmark.isNotEmpty
                  ? warung.addressLandmark
                  : 'Patokan alamat kos belum diisi.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    hasGps
                        ? Icons.gps_fixed_rounded
                        : Icons.location_off_outlined,
                    size: 18,
                    color: hasGps
                        ? AppTheme.accentColor
                        : AppTheme.textPrimaryColor.withValues(alpha: 0.65),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasGps
                          ? 'GPS: ${warung.latitude!.toStringAsFixed(5)}, ${warung.longitude!.toStringAsFixed(5)}'
                          : 'Koordinat GPS belum tersedia — gunakan patokan kos di atas.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: hasGps ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (hasGps)
                    IconButton(
                      tooltip: 'Salin koordinat GPS',
                      onPressed: () => _handleCopyCoordinates(
                        warung.latitude!,
                        warung.longitude!,
                      ),
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingSummaryCard(
    BuildContext context,
    WarungCatalogItem warung,
  ) {
    final theme = Theme.of(context);
    final hasReviews = warung.reviewCount > 0 && warung.averageScore != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.star_outline_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Rating Rasa & Ukuran Porsi',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!hasReviews)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Column(
                  children: <Widget>[
                    const Icon(
                      Icons.rate_review_outlined,
                      size: 36,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Belum Ada Ulasan Anak Kos',
                      style: theme.textTheme.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jadilah mahasiswa pertama yang memberi skor rasa 1–10 dan info ukuran porsi warung ini.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...<Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(
                          '${warung.averageScore!.toStringAsFixed(1)} / 10',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                        Text(
                          warung.averageTasteLabel ?? '-',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Berdasarkan ${warung.reviewCount} ulasan mahasiswa',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (warung.dominantPortion != null)
                          Row(
                            children: <Widget>[
                              const Icon(
                                Icons.rice_bowl_outlined,
                                size: 16,
                                color: AppTheme.accentColor,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Porsi terbanyak: ${warung.dominantPortion}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppTheme.accentColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (warung.portionBreakdown.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: warung.portionBreakdown.entries.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                      child: Text(
                        '${entry.key}: ${entry.value}x',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ],
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleOpenReviews(warung),
                    icon: const Icon(
                      Icons.forum_outlined,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
                    label: Text(
                      'Lihat Ulasan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppTheme.primaryColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleWriteReview(warung),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Tulis Review'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSectionCard(BuildContext context, WarungCatalogItem warung) {
    final theme = Theme.of(context);
    final menus = warung.menus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar Menu (${menus.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (menus.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Column(
                  children: <Widget>[
                    const Icon(
                      Icons.menu_book_outlined,
                      size: 36,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Daftar Menu Belum Tersedia',
                      style: theme.textTheme.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Belum ada rincian menu yang dicatat untuk warung ini.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: menus.length,
                separatorBuilder: (_, _) => Divider(
                  height: 20,
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.12),
                ),
                itemBuilder: (BuildContext context, int index) {
                  final menu = menus[index];
                  final isBabi = menu.foodType == 'Babi';
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              menu.menuName,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                if (menu.category.isNotEmpty)
                                  _buildTag(
                                    theme,
                                    menu.category,
                                    AppTheme.backgroundColor,
                                    AppTheme.textPrimaryColor,
                                  ),
                                if (menu.foodType.isNotEmpty)
                                  _buildTag(
                                    theme,
                                    menu.foodType,
                                    isBabi
                                        ? AppTheme.secondaryColor.withValues(
                                            alpha: 0.14,
                                          )
                                        : AppTheme.primaryColor.withValues(
                                            alpha: 0.16,
                                          ),
                                    isBabi
                                        ? AppTheme.secondaryColor
                                        : AppTheme.textPrimaryColor,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _formatRupiah(menu.price),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppTheme.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(
    ThemeData theme,
    String text,
    Color backgroundColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPriceListPhotoCard(BuildContext context, String url) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.receipt_long_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Foto Daftar Harga', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppTheme.backgroundColor,
                alignment: Alignment.center,
                child: Text(
                  'Foto daftar harga gagal dimuat.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
