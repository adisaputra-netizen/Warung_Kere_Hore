import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/warung_catalog_repository.dart';
import '../providers/warung_catalog_provider.dart';

/// Screen 8 (`TASK-08`): Filter Ketat Berlapis (Halal/Non-Halal, Rentang Harga,
/// 4 Kategori Menu, dan 5 Jenis Bahan Utama) dengan pratinjau jumlah hasil.
///
/// Mematuhi pola `Screen -> Provider -> Repository` tanpa mengakses Supabase
/// atau SQLite secara langsung, serta menerapkan penuh Design System [AppTheme].
class WarungFilterScreen extends StatefulWidget {
  const WarungFilterScreen({
    super.key,
    this.initialMaxPrice,
  });

  /// Batas harga maksimal awal opsional (mis. diteruskan dari Smart Budget Matcher).
  final int? initialMaxPrice;

  @override
  State<WarungFilterScreen> createState() => _WarungFilterScreenState();
}

class _WarungFilterScreenState extends State<WarungFilterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  String? _selectedHalalStatus;
  final Set<String> _selectedCategories = <String>{};
  final Set<String> _selectedFoodTypes = <String>{};
  String? _priceValidationError;

  @override
  void initState() {
    super.initState();
    final provider = context.read<WarungCatalogProvider>();
    final active = provider.activeFilter;

    _selectedHalalStatus = active.halalStatus;
    _selectedCategories.addAll(active.categories);
    _selectedFoodTypes.addAll(active.foodTypes);

    if (active.minPrice != null) {
      _minPriceController.text = active.minPrice.toString();
    }

    final initialMax = active.maxPrice ?? widget.initialMaxPrice;
    if (initialMax != null && initialMax > 0) {
      _maxPriceController.text = initialMax.toString();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final currentProvider = context.read<WarungCatalogProvider>();
      currentProvider.clearFilterError();
      if (!currentProvider.hasLoadedOnce && !currentProvider.isLoading) {
        currentProvider.loadApprovedWarungs();
      }
    });
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  int? _parsePriceInput(String rawText) {
    final cleaned = rawText.trim().replaceAll('.', '').replaceAll(',', '');
    if (cleaned.isEmpty) {
      return null;
    }
    return int.tryParse(cleaned);
  }

  WarungFilterCriteria _buildDraftCriteria() {
    return WarungFilterCriteria(
      halalStatus: _selectedHalalStatus,
      minPrice: _parsePriceInput(_minPriceController.text),
      maxPrice: _parsePriceInput(_maxPriceController.text),
      categories: Set<String>.unmodifiable(_selectedCategories),
      foodTypes: Set<String>.unmodifiable(_selectedFoodTypes),
    );
  }

  bool get _hasHalalBabiConflict =>
      _selectedHalalStatus == AppConstants.halalStatusHalal &&
      _selectedFoodTypes.contains('Babi');

  bool _validateInputs(WarungCatalogProvider provider) {
    final isFormValid = _formKey.currentState?.validate() ?? true;
    final minText = _minPriceController.text.trim();
    final maxText = _maxPriceController.text.trim();

    final minVal = _parsePriceInput(minText);
    final maxVal = _parsePriceInput(maxText);

    if (minText.isNotEmpty && minVal == null) {
      setState(() {
        _priceValidationError = 'Harga minimal harus berupa angka yang valid.';
      });
      return false;
    }
    if (maxText.isNotEmpty && maxVal == null) {
      setState(() {
        _priceValidationError = 'Harga maksimal harus berupa angka yang valid.';
      });
      return false;
    }

    final rangeError = provider.validatePriceRange(minVal, maxVal);
    setState(() {
      _priceValidationError = rangeError;
    });

    return isFormValid && rangeError == null;
  }

  Future<void> _handleApplyFilter() async {
    final provider = context.read<WarungCatalogProvider>();
    if (!_validateInputs(provider)) {
      if (_priceValidationError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_priceValidationError!)),
        );
      }
      return;
    }

    final criteria = _buildDraftCriteria();
    final success = await provider.applyFilter(criteria);

    if (!mounted) {
      return;
    }

    if (success) {
      final resultCount = provider.warungs.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resultCount == 0
                ? 'Filter diterapkan: tidak ada warung yang cocok.'
                : 'Filter diterapkan: $resultCount warung ditemukan.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  void _handleResetFilter() {
    setState(() {
      _selectedHalalStatus = null;
      _selectedCategories.clear();
      _selectedFoodTypes.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
      _priceValidationError = null;
    });
    context.read<WarungCatalogProvider>().resetLayeredFilter();
  }

  void _handleUseSmartBudget(int budgetLimit) {
    setState(() {
      _minPriceController.clear();
      _maxPriceController.text = budgetLimit.toString();
      _priceValidationError = null;
    });
    context.read<WarungCatalogProvider>().clearFilterError();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<WarungCatalogProvider>();
    final draft = _buildDraftCriteria();
    final previewCount = provider.previewMatchingCount(draft);
    final budgetLimit = provider.budgetMaxPerMeal ?? widget.initialMaxPrice;
    final isBusy = provider.isApplyingFilter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filter Ketat Berlapis'),
        actions: <Widget>[
          TextButton(
            onPressed: isBusy ? null : _handleResetFilter,
            child: Text(
              'Reset',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppTheme.cardColor,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: <Widget>[
                    if (provider.filterErrorMessage != null) ...<Widget>[
                      _buildErrorBanner(theme, provider),
                      const SizedBox(height: 12),
                    ],
                    _buildHalalSection(theme, isBusy),
                    const SizedBox(height: 12),
                    _buildPriceRangeSection(theme, provider, budgetLimit, isBusy),
                    const SizedBox(height: 12),
                    _buildCategorySection(theme, isBusy),
                    const SizedBox(height: 12),
                    _buildFoodTypeSection(theme, isBusy),
                    const SizedBox(height: 12),
                    _buildPreviewSection(theme, provider, draft, previewCount),
                  ],
                ),
              ),
            ),
            _buildBottomActionBar(theme, isBusy, previewCount, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(ThemeData theme, WarungCatalogProvider provider) {
    return Card(
      color: AppTheme.secondaryColor.withValues(alpha: 0.1),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.wifi_off_rounded,
              color: AppTheme.secondaryColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                provider.filterErrorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: provider.isApplyingFilter ? null : _handleApplyFilter,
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

  Widget _buildHalalSection(ThemeData theme, bool isBusy) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.verified_outlined,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Status Kehalalan', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Pilih filter ketat Halal atau Non-Halal sesuai kebutuhan Anda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _buildHalalChip(
                  theme: theme,
                  label: 'Semua',
                  icon: Icons.restaurant_menu_rounded,
                  selected: _selectedHalalStatus == null,
                  activeColor: AppTheme.primaryColor,
                  onSelected: isBusy
                      ? null
                      : () {
                          setState(() => _selectedHalalStatus = null);
                          context.read<WarungCatalogProvider>().clearFilterError();
                        },
                ),
                _buildHalalChip(
                  theme: theme,
                  label: 'Halal',
                  icon: Icons.verified_rounded,
                  selected: _selectedHalalStatus == AppConstants.halalStatusHalal,
                  activeColor: AppTheme.accentColor,
                  onSelected: isBusy
                      ? null
                      : () {
                          setState(
                            () => _selectedHalalStatus =
                                AppConstants.halalStatusHalal,
                          );
                          context.read<WarungCatalogProvider>().clearFilterError();
                        },
                ),
                _buildHalalChip(
                  theme: theme,
                  label: 'Non-Halal',
                  icon: Icons.warning_amber_rounded,
                  selected:
                      _selectedHalalStatus == AppConstants.halalStatusNonHalal,
                  activeColor: AppTheme.secondaryColor,
                  onSelected: isBusy
                      ? null
                      : () {
                          setState(
                            () => _selectedHalalStatus =
                                AppConstants.halalStatusNonHalal,
                          );
                          context.read<WarungCatalogProvider>().clearFilterError();
                        },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHalalChip({
    required ThemeData theme,
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required VoidCallback? onSelected,
  }) {
    return ChoiceChip(
      selected: selected,
      onSelected: onSelected == null ? null : (_) => onSelected(),
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? AppTheme.cardColor : activeColor,
      ),
      label: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: selected ? AppTheme.cardColor : AppTheme.textPrimaryColor,
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      selectedColor: activeColor,
      showCheckmark: false,
      side: BorderSide(
        color: selected ? activeColor : activeColor.withValues(alpha: 0.35),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
    );
  }

  Widget _buildPriceRangeSection(
    ThemeData theme,
    WarungCatalogProvider provider,
    int? budgetLimit,
    bool isBusy,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.payments_outlined,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Rentang Harga (Rp)', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _minPriceController,
                    enabled: !isBusy,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Harga Minimal',
                      hintText: 'Contoh: 5000',
                      prefixText: 'Rp ',
                    ),
                    onChanged: (_) {
                      setState(() => _priceValidationError = null);
                      provider.clearFilterError();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maxPriceController,
                    enabled: !isBusy,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Harga Maksimal',
                      hintText: 'Contoh: 15000',
                      prefixText: 'Rp ',
                    ),
                    onChanged: (_) {
                      setState(() => _priceValidationError = null);
                      provider.clearFilterError();
                    },
                  ),
                ),
              ],
            ),
            if (_priceValidationError != null) ...<Widget>[
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppTheme.secondaryColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _priceValidationError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.secondaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (budgetLimit != null && budgetLimit > 0) ...<Widget>[
              const SizedBox(height: 12),
              ActionChip(
                onPressed: isBusy
                    ? null
                    : () => _handleUseSmartBudget(budgetLimit),
                avatar: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppTheme.accentColor,
                ),
                label: Text(
                  'Pakai Batas Smart Budget (${_formatRupiah(budgetLimit)})',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppTheme.accentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor: AppTheme.accentColor.withValues(alpha: 0.1),
                side: BorderSide(
                  color: AppTheme.accentColor.withValues(alpha: 0.35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(ThemeData theme, bool isBusy) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.category_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Kategori Menu (4)', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Bisa memilih lebih dari satu kategori menu.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.foodCategories.map((category) {
                final selected = _selectedCategories.contains(category);
                return FilterChip(
                  selected: selected,
                  onSelected: isBusy
                      ? null
                      : (bool isNowSelected) {
                          setState(() {
                            if (isNowSelected) {
                              _selectedCategories.add(category);
                            } else {
                              _selectedCategories.remove(category);
                            }
                          });
                          context.read<WarungCatalogProvider>().clearFilterError();
                        },
                  label: Text(
                    category,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppTheme.cardColor
                          : AppTheme.textPrimaryColor,
                    ),
                  ),
                  backgroundColor: AppTheme.backgroundColor,
                  selectedColor: AppTheme.primaryColor,
                  checkmarkColor: AppTheme.cardColor,
                  side: BorderSide(
                    color: selected
                        ? AppTheme.primaryColor
                        : AppTheme.primaryColor.withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodTypeSection(ThemeData theme, bool isBusy) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.lunch_dining_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text('Jenis Bahan Utama (5)', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Saring warung berdasarkan lauk atau bahan utama favorit Anda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.foodTypes.map((foodType) {
                final selected = _selectedFoodTypes.contains(foodType);
                final isBabi = foodType == 'Babi';
                final chipColor = isBabi
                    ? AppTheme.secondaryColor
                    : AppTheme.primaryColor;

                return FilterChip(
                  selected: selected,
                  onSelected: isBusy
                      ? null
                      : (bool isNowSelected) {
                          setState(() {
                            if (isNowSelected) {
                              _selectedFoodTypes.add(foodType);
                            } else {
                              _selectedFoodTypes.remove(foodType);
                            }
                          });
                          context.read<WarungCatalogProvider>().clearFilterError();
                        },
                  label: Text(
                    foodType,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppTheme.cardColor
                          : AppTheme.textPrimaryColor,
                    ),
                  ),
                  backgroundColor: AppTheme.backgroundColor,
                  selectedColor: chipColor,
                  checkmarkColor: AppTheme.cardColor,
                  side: BorderSide(
                    color: selected
                        ? chipColor
                        : chipColor.withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                );
              }).toList(growable: false),
            ),
            if (_hasHalalBabiConflict) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppTheme.secondaryColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kombinasi Halal + Babi tidak akan menghasilkan warung karena semua warung berlauk Babi dikunci sebagai Non-Halal.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondaryColor,
                          fontWeight: FontWeight.w500,
                        ),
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

  Widget _buildPreviewSection(
    ThemeData theme,
    WarungCatalogProvider provider,
    WarungFilterCriteria draft,
    int previewCount,
  ) {
    // State Loading saat data awal katalog belum selesai dimuat.
    if (provider.isLoading && !provider.hasLoadedOnce) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Menghitung pratinjau warung terverifikasi...',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Empty State jelas bila kombinasi filter terlalu ketat.
    if (provider.hasLoadedOnce && previewCount == 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              const Icon(
                Icons.search_off_rounded,
                size: 40,
                color: AppTheme.secondaryColor,
              ),
              const SizedBox(height: 8),
              Text(
                '0 Warung Cocok',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _hasHalalBabiConflict
                    ? 'Kombinasi Halal dan Babi bertentangan. Ubah pilihan atau reset filter.'
                    : 'Kombinasi filter terlalu ketat untuk warung APPROVED saat ini.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: provider.isApplyingFilter ? null : _handleResetFilter,
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  color: AppTheme.primaryColor,
                ),
                label: Text(
                  'Reset Filter',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppTheme.primaryColor,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: AppTheme.accentColor.withValues(alpha: 0.1),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.check_circle_outline_rounded,
              color: AppTheme.accentColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                provider.hasLoadedOnce
                    ? 'Pratinjau: $previewCount warung terverifikasi cocok${draft.hasAnyFilter ? ' (${draft.activeFilterCount} filter aktif)' : ''}.'
                    : 'Tekan Terapkan Filter untuk memuat hasil warung dari server.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(
    ThemeData theme,
    bool isBusy,
    int previewCount,
    WarungCatalogProvider provider,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        border: Border(
          top: BorderSide(
            color: AppTheme.textPrimaryColor.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: isBusy ? null : _handleResetFilter,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: AppTheme.primaryColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              child: Text(
                'Reset Filter',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: isBusy ? null : _handleApplyFilter,
              child: isBusy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.cardColor,
                      ),
                    )
                  : Text(
                      provider.hasLoadedOnce
                          ? 'Terapkan ($previewCount Warung)'
                          : 'Terapkan Filter',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
