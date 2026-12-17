import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../data/budget_models.dart';
import '../providers/budget_provider.dart';

/// Screen 4 (`TASK-04`) — Kalkulator Saldo Harian (*Smart Budget Matcher*).
///
/// Mengikuti arsitektur wajib `Screen -> Provider -> Repository`:
/// tidak mengimpor `sqflite` maupun `supabase_flutter` secara langsung.
class BudgetCalculatorScreen extends StatefulWidget {
  const BudgetCalculatorScreen({
    super.key,
    this.onFindWarungByBudget,
  });

  /// Callback opsional untuk integrasi langsung dengan modul katalog warung
  /// (`WarungCatalogProvider.applyBudgetLimit(maxPrice)`).
  /// Jika `null`, tombol pintas akan menavigasi ke route `/warung-filter`
  /// dengan argumen `{'initialMaxPrice': maxPrice}` sesuai kontrak `AppRoutes`.
  final ValueChanged<int>? onFindWarungByBudget;

  @override
  State<BudgetCalculatorScreen> createState() => _BudgetCalculatorScreenState();
}

class _BudgetCalculatorScreenState extends State<BudgetCalculatorScreen> {
  static const List<int> _budgetPresets = <int>[15000, 20000, 25000, 30000];
  static const List<int> _mealPresets = <int>[1, 2, 3, 4];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _mealTargetController = TextEditingController();

  bool _hasSubmittedOnce = false;
  String? _syncedBudgetSignature;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _loadInitialBudget();
    });
  }

  @override
  void dispose() {
    _budgetController.dispose();
    _mealTargetController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialBudget() async {
    final provider = context.read<BudgetProvider>();
    await provider.loadTodayBudget();
    if (!mounted) {
      return;
    }
    _syncFormWithBudget(provider.todayBudget, force: true);
  }

  void _syncFormWithBudget(
    DailyBudget? budget, {
    bool force = false,
    String? signatureOverride,
  }) {
    final signature = signatureOverride ??
        (budget == null
            ? 'empty'
            : '${budget.userId}|${budget.budgetDate}|${budget.id ?? 'none'}');
    if (!force && _syncedBudgetSignature == signature) {
      return;
    }
    _syncedBudgetSignature = signature;

    if (budget == null) {
      _budgetController.clear();
      _mealTargetController.clear();
    } else {
      _budgetController.text = budget.totalBudget.toString();
      _mealTargetController.text = budget.mealTarget.toString();
    }
  }

  int? _parseStrictInteger(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return null;
    }
    return int.tryParse(trimmed);
  }

  String? _validateTotalBudget(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Saldo makan harian wajib diisi.';
    }
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return 'Masukkan nominal saldo berupa angka bulat (tanpa huruf atau simbol).';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Nominal saldo terlalu besar atau tidak valid.';
    }
    if (parsed <= 0) {
      return 'Saldo makan harian harus lebih besar dari Rp0.';
    }
    return null;
  }

  String? _validateMealTarget(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Target frekuensi makan wajib diisi.';
    }
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return 'Masukkan target makan berupa angka bulat (contoh: 2 atau 3).';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Target frekuensi makan tidak valid.';
    }
    if (parsed < 1) {
      return 'Target frekuensi makan minimal 1 kali sehari.';
    }
    return null;
  }

  int? _computeLivePreviewPerMeal() {
    final budget = _parseStrictInteger(_budgetController.text);
    final mealTarget = _parseStrictInteger(_mealTargetController.text);
    if (budget == null || budget <= 0 || mealTarget == null || mealTarget < 1) {
      return null;
    }
    return BudgetFormatter.calculateMaxPerMeal(
      remainingBalance: budget,
      remainingMealTarget: mealTarget,
    );
  }

  Future<void> _handleSaveBudget() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasSubmittedOnce = true;
    });

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final totalBudget = _parseStrictInteger(_budgetController.text)!;
    final mealTarget = _parseStrictInteger(_mealTargetController.text)!;

    final provider = context.read<BudgetProvider>();
    final isSuccess = await provider.saveDailyBudget(
      totalBudget: totalBudget,
      mealTarget: mealTarget,
    );

    if (!mounted) {
      return;
    }

    if (isSuccess) {
      _syncFormWithBudget(provider.todayBudget, force: true);
      final maxPerMeal = provider.activeMaxPerMeal ?? 0;
      _showSnackBar(
        'Anggaran tersimpan offline! Batas makanmu sekarang '
        '${BudgetFormatter.formatRupiah(maxPerMeal)}/porsi.',
        backgroundColor: AppTheme.accentColor,
      );
    } else {
      _showSnackBar(
        provider.errorMessage ??
            'Gagal menyimpan anggaran harian. Silakan coba lagi.',
        backgroundColor: AppTheme.secondaryColor,
      );
    }
  }

  Future<void> _handleFindWarungByBudget(int maxPerMeal) async {
    final customHandler = widget.onFindWarungByBudget;
    if (customHandler != null) {
      customHandler(maxPerMeal);
      return;
    }

    await _navigateSafely(
      routeName: BudgetRoutes.warungFilter,
      arguments: <String, dynamic>{'initialMaxPrice': maxPerMeal},
      fallbackMessage:
          'Katalog filter warung (${BudgetRoutes.warungFilter}) dengan batas '
          '${BudgetFormatter.formatRupiah(maxPerMeal)} belum terhubung di navigasi utama.',
    );
  }

  Future<void> _handleOpenAddExpense(String budgetDate) async {
    final navigated = await _navigateSafely(
      routeName: BudgetRoutes.addExpense,
      arguments: <String, dynamic>{'budgetDate': budgetDate},
      fallbackMessage:
          'Halaman Catat Pengeluaran (${BudgetRoutes.addExpense}) belum terhubung di navigasi utama.',
    );
    if (navigated && mounted) {
      await context.read<BudgetProvider>().loadTodayBudget();
    }
  }

  Future<void> _handleOpenBudgetHistory() async {
    final navigated = await _navigateSafely(
      routeName: BudgetRoutes.budgetHistory,
      fallbackMessage:
          'Halaman Riwayat & Rekap Saldo (${BudgetRoutes.budgetHistory}) belum terhubung di navigasi utama.',
    );
    if (navigated && mounted) {
      await context.read<BudgetProvider>().loadTodayBudget();
    }
  }

  Future<bool> _navigateSafely({
    required String routeName,
    Object? arguments,
    required String fallbackMessage,
  }) async {
    try {
      await Navigator.of(context).pushNamed(routeName, arguments: arguments);
      return true;
    } catch (_) {
      if (mounted) {
        _showSnackBar(fallbackMessage, backgroundColor: AppTheme.textPrimaryColor);
      }
      return false;
    }
  }

  void _showSnackBar(String message, {required Color backgroundColor}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Kalkulator Saldo Harian'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Riwayat & Rekap Saldo',
            onPressed: _handleOpenBudgetHistory,
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: Consumer<BudgetProvider>(
        builder: (BuildContext context, BudgetProvider provider, Widget? child) {
          final contextSignature =
              '${provider.effectiveUserId}|${provider.todayDateKey}|'
              '${provider.todayBudget?.id ?? 'none'}';
          if (provider.hasInitialized &&
              !provider.isBusy &&
              _syncedBudgetSignature != contextSignature) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) {
                return;
              }
              _syncFormWithBudget(
                provider.todayBudget,
                signatureOverride: contextSignature,
              );
            });
          }

          final formattedDate = BudgetFormatter.formatDisplayDate(provider.today);
          final showInitialLoading =
              provider.isLoading && !provider.hasBudgetToday;

          return RefreshIndicator(
            color: AppTheme.primaryColor,
            backgroundColor: AppTheme.cardColor,
            onRefresh: () async {
              await provider.loadTodayBudget();
              if (mounted) {
                _syncFormWithBudget(provider.todayBudget);
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeaderBanner(textTheme, formattedDate),
                  const SizedBox(height: 16),
                  if (provider.errorMessage != null) ...<Widget>[
                    _buildErrorBanner(
                      textTheme: textTheme,
                      message: provider.errorMessage!,
                      isBusy: provider.isBusy,
                      onRetry: () => provider.loadTodayBudget(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (showInitialLoading)
                    _buildLoadingCard(textTheme)
                  else if (!provider.hasBudgetToday)
                    _buildEmptyBudgetCard(textTheme)
                  else
                    _buildSummaryCard(
                      textTheme: textTheme,
                      provider: provider,
                    ),
                  const SizedBox(height: 16),
                  _buildBudgetFormCard(
                    textTheme: textTheme,
                    provider: provider,
                  ),
                  const SizedBox(height: 16),
                  _buildQuickNavigationCard(
                    textTheme: textTheme,
                    provider: provider,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(TextTheme textTheme, String formattedDate) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: const Icon(
                Icons.calculate_outlined,
                color: AppTheme.primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Smart Budget Matcher',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formattedDate,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.offline_pin_outlined,
                    size: 15,
                    color: AppTheme.accentColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Offline',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.w600,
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

  Widget _buildLoadingCard(TextTheme textTheme) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: <Widget>[
            const CircularProgressIndicator(color: AppTheme.primaryColor),
            const SizedBox(height: 16),
            Text(
              'Memuat anggaran makan hari ini...',
              style: textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Membaca data saldo harian dari penyimpanan lokal perangkat.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyBudgetCard(TextTheme textTheme) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 36,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Anggaran Hari Ini Belum Diatur',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Masukkan saldo makan harian dan target frekuensi makan di bawah '
              'agar kami hitungkan batas aman per porsi. Data disimpan 100% '
              'offline di perangkatmu.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner({
    required TextTheme textTheme,
    required String message,
    required bool isBusy,
    required VoidCallback onRetry,
  }) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        side: BorderSide(
          color: AppTheme.secondaryColor.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.error_outline_rounded,
              color: AppTheme.secondaryColor,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Terjadi Kendala Penyimpanan Lokal',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message, style: textTheme.bodySmall),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: isBusy ? null : onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.secondaryColor,
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
  }) {
    final budget = provider.todayBudget!;
    final remainingBalance = provider.remainingBalance ?? budget.totalBudget;
    final activeMaxPerMeal = provider.activeMaxPerMeal ?? 0;
    final isOverbudget = provider.isOverbudget;
    final statusColor =
        isOverbudget ? AppTheme.secondaryColor : AppTheme.accentColor;

    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Batas Rekomendasi per Porsi',
                    style: textTheme.titleSmall,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        isOverbudget
                            ? Icons.warning_amber_rounded
                            : Icons.verified_outlined,
                        size: 16,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isOverbudget ? 'Overbudget' : 'Saldo Aman',
                        style: textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Flexible(
                  child: Text(
                    BudgetFormatter.formatRupiah(activeMaxPerMeal),
                    style: textTheme.headlineMedium?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '/ porsi',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Dihitung dari sisa saldo ${BudgetFormatter.formatRupiah(remainingBalance)} '
              'untuk sisa target ${provider.remainingMealTarget}x makan utama.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
              ),
            ),
            if (isOverbudget) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_rounded,
                      color: AppTheme.secondaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pengeluaran hari ini melebihi saldo harian '
                        '(${BudgetFormatter.formatRupiah(remainingBalance)}). '
                        'Pertimbangkan menaikkan anggaran atau hemat di sesi berikutnya.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondaryColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.savings_outlined,
                    label: 'Saldo Harian',
                    value: BudgetFormatter.formatRupiah(budget.totalBudget),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'Terpakai',
                    value: BudgetFormatter.formatRupiah(
                      provider.totalSpentToday,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Sisa Saldo',
                    value: BudgetFormatter.formatRupiah(remainingBalance),
                    valueColor: statusColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.restaurant_outlined,
                    label: 'Target Makan',
                    value:
                        '${provider.remainingMealTarget}/${budget.mealTarget}x sisa',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: provider.isBusy
                  ? null
                  : () => _handleFindWarungByBudget(activeMaxPerMeal),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(
                'Cari Warung <= ${BudgetFormatter.formatRupiah(activeMaxPerMeal)}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetFormCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
  }) {
    final livePreview = _computeLivePreviewPerMeal();

    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          autovalidateMode: _hasSubmittedOnce
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                provider.hasBudgetToday
                    ? 'Ubah Anggaran Hari Ini'
                    : 'Atur Anggaran Makan Hari Ini',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Saldo dan target makan akan disimpan untuk tanggal hari ini dan '
                'otomatis menyesuaikan batas porsi.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('budget_total_input'),
                controller: _budgetController,
                enabled: !provider.isSaving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: _validateTotalBudget,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Saldo Makan Harian (Rp)',
                  hintText: 'Contoh: 20000',
                  prefixIcon: Icon(Icons.payments_outlined),
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _budgetPresets.map((int preset) {
                  final isSelected =
                      _parseStrictInteger(_budgetController.text) == preset;
                  return ChoiceChip(
                    label: Text(BudgetFormatter.formatRupiah(preset)),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                    backgroundColor: AppTheme.backgroundColor,
                    labelStyle: textTheme.labelSmall?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: AppTheme.textPrimaryColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    onSelected: provider.isSaving
                        ? null
                        : (_) {
                            setState(() {
                              _budgetController.text = preset.toString();
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('budget_meal_target_input'),
                controller: _mealTargetController,
                enabled: !provider.isSaving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                validator: _validateMealTarget,
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _handleSaveBudget(),
                decoration: const InputDecoration(
                  labelText: 'Target Frekuensi Makan (kali/hari)',
                  hintText: 'Contoh: 2 atau 3',
                  prefixIcon: Icon(Icons.fastfood_outlined),
                  suffixText: 'x / hari',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _mealPresets.map((int mealCount) {
                  final isSelected =
                      _parseStrictInteger(_mealTargetController.text) ==
                      mealCount;
                  return ChoiceChip(
                    label: Text('${mealCount}x makan'),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                    backgroundColor: AppTheme.backgroundColor,
                    labelStyle: textTheme.labelSmall?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: AppTheme.textPrimaryColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    onSelected: provider.isSaving
                        ? null
                        : (_) {
                            setState(() {
                              _mealTargetController.text = mealCount.toString();
                            });
                          },
                  );
                }).toList(),
              ),
              if (livePreview != null) ...<Widget>[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.tips_and_updates_outlined,
                        color: AppTheme.accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Estimasi batas awal: '
                          '${BudgetFormatter.formatRupiah(livePreview)} / porsi',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppTheme.accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                key: const Key('budget_save_button'),
                onPressed: provider.isSaving ? null : _handleSaveBudget,
                child: provider.isSaving
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppTheme.cardColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Menyimpan ke SQLite...',
                            style: textTheme.labelLarge?.copyWith(
                              color: AppTheme.cardColor,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(Icons.save_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            provider.hasBudgetToday
                                ? 'Perbarui Anggaran Harian'
                                : 'Hitung & Simpan Anggaran',
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickNavigationCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
  }) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Pintasan Pencatatan Makan', style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              'Catat setiap pengeluaran makan atau lihat rekap harian secara offline.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('nav_add_expense_button'),
                    onPressed: provider.isSaving
                        ? null
                        : () => _handleOpenAddExpense(provider.todayDateKey),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                    ),
                    icon: const Icon(
                      Icons.add_shopping_cart_rounded,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    label: const Text('Catat Makan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('nav_budget_history_button'),
                    onPressed: provider.isSaving
                        ? null
                        : _handleOpenBudgetHistory,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimaryColor,
                      side: const BorderSide(color: AppTheme.accentColor),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                    ),
                    icon: const Icon(
                      Icons.history_rounded,
                      color: AppTheme.accentColor,
                      size: 20,
                    ),
                    label: const Text('Riwayat Saldo'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                icon,
                size: 16,
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              color: valueColor ?? AppTheme.textPrimaryColor,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
