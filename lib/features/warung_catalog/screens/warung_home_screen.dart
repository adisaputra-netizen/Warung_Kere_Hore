import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/warung_catalog_repository.dart';
import '../providers/warung_catalog_provider.dart';
import 'warung_detail_screen.dart';
import 'warung_filter_screen.dart';

/// Screen 7 (`TASK-07`): Beranda & Eksplorasi Warung Terverifikasi (`APPROVED`).
///
/// Mematuhi pola `Screen -> Provider -> Repository` tanpa mengakses Supabase
/// atau SQLite secara langsung, serta menerapkan Design System [AppTheme].
class WarungHomeScreen extends StatefulWidget {
  const WarungHomeScreen({
    super.key,
    this.activeMaxPerMeal,
    this.onOpenFilter,
    this.onOpenBudgetCalculator,
    this.onSelectWarung,
  });

  /// Batas harga per porsi (Rp) aktif dari Smart Budget Matcher (opsional).
  final int? activeMaxPerMeal;

  /// Callback menuju Screen 8 (Filter Ketat Berlapis) pada `TASK-08`.
  final VoidCallback? onOpenFilter;

  /// Callback opsional menuju Screen 4 jika pengguna ingin mengatur saldo harian.
  final VoidCallback? onOpenBudgetCalculator;

  /// Callback menuju Screen 9 (Detail Warung) pada `TASK-09`.
  final ValueChanged<WarungCatalogItem>? onSelectWarung;

  @override
  State<WarungHomeScreen> createState() => _WarungHomeScreenState();
}

class _WarungHomeScreenState extends State<WarungHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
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
      final provider = context.read<WarungCatalogProvider>();
      if (widget.activeMaxPerMeal != null) {
        provider.syncBudgetLimit(widget.activeMaxPerMeal);
      }
      if (!provider.hasLoadedOnce && !provider.isLoading) {
        provider.loadApprovedWarungs();
      }
    });
  }

  @override
  void didUpdateWidget(covariant WarungHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeMaxPerMeal != oldWidget.activeMaxPerMeal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        context.read<WarungCatalogProvider>().syncBudgetLimit(
          widget.activeMaxPerMeal,
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  void _handleSearchSubmitted(String rawValue) {
    final provider = context.read<WarungCatalogProvider>();
    final error = provider.submitSearchQuery(rawValue);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _handleToggleBudgetMatcher() {
    final provider = context.read<WarungCatalogProvider>();
    final toggled = provider.toggleBudgetMatcher(
      fallbackMaxPerMeal: widget.activeMaxPerMeal,
    );

    if (!toggled && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Atur saldo makan harian dulu di tab Budget untuk memakai Smart Budget Matcher.',
          ),
          action: widget.onOpenBudgetCalculator != null
              ? SnackBarAction(
                  label: 'Atur',
                  textColor: AppTheme.primaryColor,
                  onPressed: widget.onOpenBudgetCalculator!,
                )
              : null,
        ),
      );
    }
  }

  void _handleOpenFilter() {
    if (widget.onOpenFilter != null) {
      widget.onOpenFilter!();
      return;
    }
    final provider = context.read<WarungCatalogProvider>();
    final budgetLimit = provider.budgetMaxPerMeal ?? widget.activeMaxPerMeal;
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WarungFilterScreen(initialMaxPrice: budgetLimit),
      ),
    );
  }

  void _handleSelectWarung(WarungCatalogItem warung) {
    if (widget.onSelectWarung != null) {
      widget.onSelectWarung!(warung);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WarungDetailScreen(
          warungId: warung.id,
          initialWarung: warung,
        ),
      ),
    );
  }

  void _handleResetFilters() {
    _searchController.clear();
    context.read<WarungCatalogProvider>().resetQuickFilters();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<WarungCatalogProvider>();
    final warungs = provider.warungs;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              AppConstants.appName,
              style: theme.appBarTheme.titleTextStyle,
            ),
            Text(
              AppConstants.appSlogan,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppTheme.cardColor.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Filter Ketat Berlapis',
            onPressed: _handleOpenFilter,
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Muat Ulang Warung',
            onPressed: provider.isLoading ? null : provider.loadApprovedWarungs,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildSearchAndQuickFilterSection(context, provider),
            if (provider.errorMessage != null && warungs.isNotEmpty)
              _buildInlineErrorBanner(context, provider),
            Expanded(
              child: _buildBodyContent(context, provider, warungs),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndQuickFilterSection(
    BuildContext context,
    WarungCatalogProvider provider,
  ) {
    final theme = Theme.of(context);
    final budgetLimit = provider.budgetMaxPerMeal ?? widget.activeMaxPerMeal;
    final isBudgetActive = provider.isBudgetMatcherActive && budgetLimit != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: provider.updateSearchQuery,
            onSubmitted: _handleSearchSubmitted,
            decoration: InputDecoration(
              hintText: 'Cari nama warung, patokan kos, atau menu...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.textPrimaryColor,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        provider.clearSearch();
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.textPrimaryColor,
                      ),
                    )
                  : null,
              errorText: provider.searchValidationError,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              FilterChip(
                selected: isBudgetActive,
                onSelected: (_) => _handleToggleBudgetMatcher(),
                avatar: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: isBudgetActive
                      ? AppTheme.cardColor
                      : AppTheme.accentColor,
                ),
                label: Text(
                  budgetLimit != null
                      ? 'Smart Budget <= ${_formatRupiah(budgetLimit)}'
                      : 'Smart Budget Matcher',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isBudgetActive
                        ? AppTheme.cardColor
                        : AppTheme.textPrimaryColor,
                  ),
                ),
                backgroundColor: AppTheme.cardColor,
                selectedColor: AppTheme.accentColor,
                checkmarkColor: AppTheme.cardColor,
                side: BorderSide(
                  color: isBudgetActive
                      ? AppTheme.accentColor
                      : AppTheme.accentColor.withValues(alpha: 0.35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              ActionChip(
                onPressed: _handleOpenFilter,
                avatar: Icon(
                  Icons.filter_list_rounded,
                  size: 18,
                  color: provider.activeFilterCount > 0
                      ? AppTheme.cardColor
                      : AppTheme.primaryColor,
                ),
                label: Text(
                  provider.activeFilterCount > 0
                      ? 'Filter Berlapis (${provider.activeFilterCount})'
                      : 'Filter Berlapis',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: provider.activeFilterCount > 0
                        ? AppTheme.cardColor
                        : AppTheme.textPrimaryColor,
                  ),
                ),
                backgroundColor: provider.activeFilterCount > 0
                    ? AppTheme.primaryColor
                    : AppTheme.cardColor,
                side: BorderSide(
                  color: provider.activeFilterCount > 0
                      ? AppTheme.primaryColor
                      : AppTheme.primaryColor.withValues(alpha: 0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              if (provider.hasActiveQuickFilters)
                TextButton.icon(
                  onPressed: _handleResetFilters,
                  icon: const Icon(
                    Icons.restart_alt_rounded,
                    size: 18,
                    color: AppTheme.secondaryColor,
                  ),
                  label: Text(
                    'Reset',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(
                Icons.verified_outlined,
                size: 16,
                color: AppTheme.accentColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Menampilkan ${provider.warungs.length} warung terverifikasi di Singaraja',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInlineErrorBanner(
    BuildContext context,
    WarungCatalogProvider provider,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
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
                  provider.errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.secondaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: provider.isLoading
                    ? null
                    : provider.loadApprovedWarungs,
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
      ),
    );
  }

  Widget _buildBodyContent(
    BuildContext context,
    WarungCatalogProvider provider,
    List<WarungCatalogItem> warungs,
  ) {
    // 1. State Loading (pemuatan awal).
    if (provider.isLoading && !provider.hasLoadedOnce) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Memuat katalog warung terverifikasi...',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // 2. State Error (gagal muat & belum ada data yang tampil).
    if (provider.errorMessage != null && warungs.isEmpty) {
      return _buildErrorState(context, provider);
    }

    // 3. Empty State (tidak ada warung APPROVED atau hasil pencarian kosong).
    if (warungs.isEmpty) {
      return _buildEmptyState(context, provider);
    }

    // 4. Data State (daftar kartu warung APPROVED dengan RefreshIndicator).
    return RefreshIndicator(
      color: AppTheme.primaryColor,
      backgroundColor: AppTheme.cardColor,
      onRefresh: provider.loadApprovedWarungs,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: warungs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int index) {
          final warung = warungs[index];
          return _WarungCard(
            warung: warung,
            formattedPriceRange: warung.priceMin == warung.priceMax
                ? _formatRupiah(warung.priceMin)
                : '${_formatRupiah(warung.priceMin)} - ${_formatRupiah(warung.priceMax)}',
            onTap: () => _handleSelectWarung(warung),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    WarungCatalogProvider provider,
  ) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 56,
                  color: AppTheme.secondaryColor,
                ),
                const SizedBox(height: 16),
                Text(
                  'Gagal Memuat Katalog',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  provider.errorMessage ??
                      'Periksa koneksi internet Anda lalu coba lagi.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: provider.isLoading
                      ? null
                      : provider.loadApprovedWarungs,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WarungCatalogProvider provider,
  ) {
    final theme = Theme.of(context);
    final isFiltered = provider.hasActiveQuickFilters;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.storefront_outlined,
                  size: 56,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(height: 16),
                Text(
                  isFiltered
                      ? 'Warung Tidak Ditemukan'
                      : 'Belum Ada Warung Terverifikasi',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  isFiltered
                      ? 'Tidak ada warung APPROVED yang cocok dengan kata kunci atau batas Smart Budget saat ini.'
                      : 'Warung baru yang diajukan mahasiswa akan tampil di sini setelah diverifikasi oleh Kurator.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: isFiltered
                      ? _handleResetFilters
                      : provider.loadApprovedWarungs,
                  icon: Icon(
                    isFiltered
                        ? Icons.restart_alt_rounded
                        : Icons.refresh_rounded,
                  ),
                  label: Text(isFiltered ? 'Reset Pencarian' : 'Muat Ulang'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu item warung pada katalog Beranda sesuai Design System [AppTheme].
class _WarungCard extends StatelessWidget {
  const _WarungCard({
    required this.warung,
    required this.formattedPriceRange,
    required this.onTap,
  });

  final WarungCatalogItem warung;
  final String formattedPriceRange;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final halalBadgeColor = warung.isHalal
        ? AppTheme.accentColor
        : AppTheme.secondaryColor;
    final halalBadgeText = warung.isHalal ? 'HALAL' : 'NON-HALAL';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildPhotoHeader(halalBadgeColor, halalBadgeText, theme),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          warung.name,
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildRatingChip(theme),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          warung.kosArea != null &&
                                  warung.addressLandmark.isNotEmpty
                              ? '${warung.kosArea} • ${warung.addressLandmark}'
                              : (warung.addressLandmark.isNotEmpty
                                    ? warung.addressLandmark
                                    : (warung.kosArea ??
                                          'Patokan alamat belum tersedia')),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textPrimaryColor.withValues(
                              alpha: 0.8,
                            ),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.payments_outlined,
                        size: 18,
                        color: AppTheme.accentColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          formattedPriceRange,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppTheme.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (warung.menus.isNotEmpty)
                        Text(
                          '${warung.menus.length} menu',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppTheme.textPrimaryColor.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoHeader(
    Color halalBadgeColor,
    String halalBadgeText,
    ThemeData theme,
  ) {
    return Stack(
      children: <Widget>[
        SizedBox(
          height: 148,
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
                        strokeWidth: 2.5,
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: halalBadgeColor,
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  warung.isHalal
                      ? Icons.verified_rounded
                      : Icons.warning_amber_rounded,
                  size: 14,
                  color: AppTheme.cardColor,
                ),
                const SizedBox(width: 4),
                Text(
                  halalBadgeText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.cardColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
            size: 40,
            color: AppTheme.primaryColor.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 6),
          Text(
            'Foto warung belum tersedia',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingChip(ThemeData theme) {
    final avg = warung.averageScore;
    final label = warung.averageTasteLabel;

    if (avg == null || label == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        ),
        child: Text(
          'Baru',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimaryColor,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.star_rounded,
            size: 16,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(width: 4),
          Text(
            '${avg.toStringAsFixed(1)} • $label',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
