import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/budget_models.dart';
import '../providers/budget_provider.dart';

/// Screen 5 (`TASK-05`) — Catat Pengeluaran Makan Harian (SQLite Offline).
///
/// Menerima argumen opsional `budgetDate` (`YYYY-MM-DD`) baik lewat constructor
/// maupun `ModalRoute.of(context)?.settings.arguments` sesuai kontrak
/// `AppRoutes` (`/add-expense`).
///
/// Mengikuti arsitektur wajib `Screen -> Provider -> Repository`:
/// tidak mengimpor `sqflite` maupun `supabase_flutter` secara langsung.
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    this.budgetDate,
  });

  /// Tanggal target pencatatan pengeluaran dalam format ISO `'YYYY-MM-DD'`.
  /// Jika `null`, akan membaca argumen route atau fallback ke hari ini.
  final String? budgetDate;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  static const List<int> _amountPresets = <int>[5000, 10000, 12000, 15000];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _warungController = TextEditingController();
  final TextEditingController _menuController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _selectedSession = AppConstants.mealSessions[1]; // 'Makan Siang'
  bool _hasSubmittedOnce = false;
  bool _hasLoadedInitialDate = false;
  String? _resolvedBudgetDate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasLoadedInitialDate) {
      return;
    }
    _hasLoadedInitialDate = true;
    _resolvedBudgetDate = _extractBudgetDateArgument();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<BudgetProvider>().loadExpensesForDate(
        budgetDate: _resolvedBudgetDate,
      );
    });
  }

  @override
  void dispose() {
    _warungController.dispose();
    _menuController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _extractBudgetDateArgument() {
    final fromConstructor = BudgetFormatter.tryParseIsoDate(widget.budgetDate);
    if (fromConstructor != null) {
      return BudgetFormatter.formatIsoDate(fromConstructor);
    }

    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    if (routeArgs is String) {
      final parsed = BudgetFormatter.tryParseIsoDate(routeArgs);
      if (parsed != null) {
        return BudgetFormatter.formatIsoDate(parsed);
      }
    } else if (routeArgs is Map) {
      final rawDate = routeArgs['budgetDate'];
      if (rawDate is String) {
        final parsed = BudgetFormatter.tryParseIsoDate(rawDate);
        if (parsed != null) {
          return BudgetFormatter.formatIsoDate(parsed);
        }
      }
    }

    return null;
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

  String? _validateRequiredText(String? value, {required String fieldLabel}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$fieldLabel wajib diisi (tidak boleh kosong atau spasi saja).';
    }
    return null;
  }

  String? _validateAmount(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Nominal pengeluaran wajib diisi.';
    }
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return 'Masukkan nominal berupa angka bulat (tanpa huruf atau simbol).';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Nominal pengeluaran terlalu besar atau tidak valid.';
    }
    if (parsed <= 0) {
      return 'Nominal pengeluaran harus lebih besar dari Rp0.';
    }
    return null;
  }

  bool get _isSelectedSessionSnack =>
      _selectedSession.trim().toLowerCase() ==
      DailyExpense.snackSessionName.toLowerCase();

  IconData _iconForSession(String session) {
    switch (session) {
      case 'Sarapan':
        return Icons.wb_sunny_outlined;
      case 'Makan Siang':
        return Icons.lunch_dining_outlined;
      case 'Makan Malam':
        return Icons.dinner_dining_outlined;
      case 'Jajan':
        return Icons.icecream_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }

  Future<void> _handleSaveExpense() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasSubmittedOnce = true;
    });

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final amount = _parseStrictInteger(_amountController.text)!;
    final provider = context.read<BudgetProvider>();
    final targetDate = _resolvedBudgetDate ?? provider.activeExpenseDate;

    final isSuccess = await provider.addExpense(
      warungName: _warungController.text,
      menuName: _menuController.text,
      amount: amount,
      mealSession: _selectedSession,
      note: _noteController.text,
      budgetDate: targetDate,
    );

    if (!mounted) {
      return;
    }

    if (isSuccess) {
      _warungController.clear();
      _menuController.clear();
      _amountController.clear();
      _noteController.clear();
      setState(() {
        _hasSubmittedOnce = false;
      });

      if (provider.isActiveDateOverbudget) {
        final remaining = provider.activeDateRemainingBalance ?? 0;
        _showSnackBar(
          'Pengeluaran tersimpan! Peringatan overbudget: sisa saldo '
          '${BudgetFormatter.formatRupiah(remaining)} (batas porsi berikutnya Rp0).',
          backgroundColor: AppTheme.secondaryColor,
        );
      } else if (provider.activeExpenseBudget != null) {
        final remaining = provider.activeDateRemainingBalance ?? 0;
        final nextMax = provider.activeDateMaxPerMeal ?? 0;
        _showSnackBar(
          'Pengeluaran tersimpan offline! Sisa saldo '
          '${BudgetFormatter.formatRupiah(remaining)}, batas berikutnya '
          '${BudgetFormatter.formatRupiah(nextMax)}/porsi.',
          backgroundColor: AppTheme.accentColor,
        );
      } else {
        _showSnackBar(
          'Pengeluaran berhasil dicatat offline! Total terpakai '
          '${BudgetFormatter.formatRupiah(provider.activeDateTotalSpent)}.',
          backgroundColor: AppTheme.accentColor,
        );
      }
    } else {
      _showSnackBar(
        provider.errorMessage ??
            'Gagal menyimpan pengeluaran makan. Silakan coba lagi.',
        backgroundColor: AppTheme.secondaryColor,
      );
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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Catat Pengeluaran Makan'),
      ),
      body: Consumer<BudgetProvider>(
        builder: (BuildContext context, BudgetProvider provider, Widget? child) {
          final targetDate = _resolvedBudgetDate ?? provider.activeExpenseDate;
          final formattedDate =
              BudgetFormatter.formatDisplayDateFromIso(targetDate);
          final expenses = provider.activeDateExpenses;

          return RefreshIndicator(
            color: AppTheme.primaryColor,
            backgroundColor: AppTheme.cardColor,
            onRefresh: () => provider.loadExpensesForDate(
              budgetDate: targetDate,
            ),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildBudgetStatusCard(
                    textTheme: textTheme,
                    provider: provider,
                    formattedDate: formattedDate,
                  ),
                  const SizedBox(height: 16),
                  if (provider.errorMessage != null) ...<Widget>[
                    _buildErrorBanner(
                      textTheme: textTheme,
                      message: provider.errorMessage!,
                      isBusy: provider.isBusy,
                      onRetry: () => provider.loadExpensesForDate(
                        budgetDate: targetDate,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _buildExpenseFormCard(
                    textTheme: textTheme,
                    provider: provider,
                  ),
                  const SizedBox(height: 16),
                  _buildExpenseListSection(
                    textTheme: textTheme,
                    provider: provider,
                    expenses: expenses,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBudgetStatusCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
    required String formattedDate,
  }) {
    final budget = provider.activeExpenseBudget;
    final remainingBalance = provider.activeDateRemainingBalance;
    final nextMaxPerMeal = provider.activeDateMaxPerMeal;
    final isOverbudget = provider.isActiveDateOverbudget;
    final statusColor =
        isOverbudget ? AppTheme.secondaryColor : AppTheme.accentColor;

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
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Status Saldo Harian',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimaryColor.withValues(
                            alpha: 0.72,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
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
            const SizedBox(height: 14),
            if (budget == null) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Budget hari ini belum diatur',
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kamu tetap bisa mencatat pengeluaran makan secara '
                            'offline. Total tercatat saat ini: '
                            '${BudgetFormatter.formatRupiah(provider.activeDateTotalSpent)}.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppTheme.textPrimaryColor.withValues(
                                alpha: 0.78,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              if (isOverbudget) ...<Widget>[
                Container(
                  key: const Key('overbudget_warning_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                    border: Border.all(
                      color: AppTheme.secondaryColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.secondaryColor,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Peringatan Overbudget (Defisit Saldo)',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppTheme.secondaryColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Total pengeluaran (${BudgetFormatter.formatRupiah(provider.activeDateTotalSpent)}) '
                              'melebihi saldo harian (${BudgetFormatter.formatRupiah(budget.totalBudget)}). '
                              'Sisa saldo ${BudgetFormatter.formatRupiah(remainingBalance ?? 0)} '
                              'dan batas rekomendasi berikutnya menjadi Rp0.',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppTheme.secondaryColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatusStatBox(
                      label: 'Sisa Saldo',
                      value: BudgetFormatter.formatRupiah(
                        remainingBalance ?? 0,
                      ),
                      valueColor: statusColor,
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusStatBox(
                      label: 'Batas Berikutnya',
                      value:
                          '${BudgetFormatter.formatRupiah(nextMaxPerMeal ?? 0)}/porsi',
                      valueColor: statusColor,
                      icon: Icons.restaurant_menu_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatusStatBox(
                      label: 'Terpakai / Saldo',
                      value:
                          '${BudgetFormatter.formatRupiah(provider.activeDateTotalSpent)} / '
                          '${BudgetFormatter.formatRupiah(budget.totalBudget)}',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusStatBox(
                      label: 'Sisa Target Makan',
                      value:
                          '${provider.activeDateRemainingMealTarget}/${budget.mealTarget}x '
                          '(Jajan: ${provider.activeDateSnackCount}x)',
                      icon: Icons.fastfood_outlined,
                    ),
                  ),
                ],
              ),
            ],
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

  Widget _buildExpenseFormCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
  }) {
    final previewAmount = _parseStrictInteger(_amountController.text);
    final budget = provider.activeExpenseBudget;
    final hasValidPreview =
        budget != null && previewAmount != null && previewAmount > 0;

    int? projectedRemaining;
    int? projectedRemainingMeals;
    int? projectedMaxPerMeal;
    if (hasValidPreview) {
      projectedRemaining =
          (provider.activeDateRemainingBalance ?? budget.totalBudget) -
          previewAmount;
      final consumedMeals =
          provider.activeDateMainMealCount + (_isSelectedSessionSnack ? 0 : 1);
      final mealDiff = budget.mealTarget - consumedMeals;
      projectedRemainingMeals = mealDiff > 0 ? mealDiff : 0;
      projectedMaxPerMeal = BudgetFormatter.calculateMaxPerMeal(
        remainingBalance: projectedRemaining,
        remainingMealTarget: projectedRemainingMeals,
      );
    }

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
              Text('Form Pengeluaran Makan', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Catat transaksi makan harianmu agar sisa saldo & batas porsi '
                'berikutnya selalu akurat meskipun tanpa internet.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('expense_warung_input'),
                controller: _warungController,
                enabled: !provider.isSavingExpense,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (String? value) => _validateRequiredText(
                  value,
                  fieldLabel: 'Nama warung',
                ),
                decoration: const InputDecoration(
                  labelText: 'Nama Warung',
                  hintText: 'Contoh: Warung Bu Ketut Banyuning',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('expense_menu_input'),
                controller: _menuController,
                enabled: !provider.isSavingExpense,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (String? value) => _validateRequiredText(
                  value,
                  fieldLabel: 'Nama menu',
                ),
                decoration: const InputDecoration(
                  labelText: 'Nama Menu',
                  hintText: 'Contoh: Nasi Campur Ayam + Es Teh',
                  prefixIcon: Icon(Icons.restaurant_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('expense_amount_input'),
                controller: _amountController,
                enabled: !provider.isSavingExpense,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: _validateAmount,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nominal Pengeluaran (Rp)',
                  hintText: 'Contoh: 12000',
                  prefixIcon: Icon(Icons.payments_outlined),
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _amountPresets.map((int preset) {
                  final isSelected =
                      _parseStrictInteger(_amountController.text) == preset;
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
                    onSelected: provider.isSavingExpense
                        ? null
                        : (_) {
                            setState(() {
                              _amountController.text = preset.toString();
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Pilihan Sesi Makan', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.mealSessions.map((String session) {
                  final isSelected = _selectedSession == session;
                  return ChoiceChip(
                    key: Key('session_chip_$session'),
                    avatar: Icon(
                      _iconForSession(session),
                      size: 16,
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                    ),
                    label: Text(session),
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
                    onSelected: provider.isSavingExpense
                        ? null
                        : (_) {
                            setState(() {
                              _selectedSession = session;
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      _isSelectedSessionSnack
                          ? Icons.info_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                      color: _isSelectedSessionSnack
                          ? AppTheme.primaryColor
                          : AppTheme.accentColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isSelectedSessionSnack
                            ? 'Sesi Jajan hanya mengurangi Sisa Saldo Harian '
                                'tanpa mengurangi Sisa Target Makan utama.'
                            : 'Sesi $_selectedSession mengurangi Sisa Saldo '
                                'Harian sekaligus mengurangi 1 porsi Sisa Target Makan.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimaryColor.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('expense_note_input'),
                controller: _noteController,
                enabled: !provider.isSavingExpense,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Contoh: Porsi kuli, sambalnya mantap',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
              ),
              if (hasValidPreview && projectedRemaining != null) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (projectedRemaining < 0
                            ? AppTheme.secondaryColor
                            : AppTheme.accentColor)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        projectedRemaining < 0
                            ? Icons.warning_amber_rounded
                            : Icons.tips_and_updates_outlined,
                        color: projectedRemaining < 0
                            ? AppTheme.secondaryColor
                            : AppTheme.accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          projectedRemaining < 0
                              ? 'Simulasi: transaksi ini akan membuat saldo defisit '
                                  '${BudgetFormatter.formatRupiah(projectedRemaining)} '
                                  '(batas porsi berikutnya Rp0). Catatan tetap dapat disimpan.'
                              : 'Simulasi setelah dicatat: sisa saldo '
                                  '${BudgetFormatter.formatRupiah(projectedRemaining)}, '
                                  'sisa target ${projectedRemainingMeals}x, batas berikutnya '
                                  '${BudgetFormatter.formatRupiah(projectedMaxPerMeal ?? 0)}/porsi.',
                          style: textTheme.bodySmall?.copyWith(
                            color: projectedRemaining < 0
                                ? AppTheme.secondaryColor
                                : AppTheme.accentColor,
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
                key: const Key('expense_save_button'),
                onPressed: provider.isSavingExpense ? null : _handleSaveExpense,
                child: provider.isSavingExpense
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
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(Icons.save_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Simpan Pengeluaran'),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseListSection({
    required TextTheme textTheme,
    required BudgetProvider provider,
    required List<DailyExpense> expenses,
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Pengeluaran Tercatat',
                    style: textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${expenses.length} transaksi',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (provider.isLoadingExpenses && expenses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: <Widget>[
                    const CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Memuat daftar pengeluaran dari SQLite...',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            else if (expenses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        size: 32,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Belum Ada Pengeluaran Hari Ini',
                      style: textTheme.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Setiap transaksi makan atau jajan yang kamu catat akan '
                      'langsung muncul di sini dan tersimpan offline.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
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
                itemCount: expenses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int index) {
                  final expense = expenses[index];
                  return _ExpenseItemTile(
                    expense: expense,
                    icon: _iconForSession(expense.mealSession),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusStatBox extends StatelessWidget {
  const _StatusStatBox({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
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
                size: 15,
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ExpenseItemTile extends StatelessWidget {
  const _ExpenseItemTile({
    required this.expense,
    required this.icon,
  });

  final DailyExpense expense;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeColor =
        expense.isSnackSession ? AppTheme.primaryColor : AppTheme.accentColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Icon(icon, size: 20, color: badgeColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                      child: Text(
                        expense.mealSession,
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      BudgetFormatter.formatTime(expense.createdAt),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  expense.menuName,
                  style: textTheme.titleSmall,
                ),
                Text(
                  expense.warungName,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                  ),
                ),
                if (expense.note != null && expense.note!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${expense.note!}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                BudgetFormatter.formatRupiah(expense.amount),
                style: textTheme.titleSmall?.copyWith(
                  color: AppTheme.textPrimaryColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                expense.isSnackSession ? 'Saldo saja' : '-1 porsi',
                style: textTheme.labelSmall?.copyWith(
                  color: badgeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
