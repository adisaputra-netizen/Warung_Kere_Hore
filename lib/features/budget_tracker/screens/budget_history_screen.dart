import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../data/budget_models.dart';
import '../providers/budget_provider.dart';

/// Screen 6 (`TASK-06`) — Riwayat & Rekap Saldo Harian (SQLite Offline).
///
/// Menampilkan riwayat gabungan dari tabel `daily_budgets` & `daily_expenses`
/// milik `user_id` aktif dengan filter rentang tanggal, badge status
/// (`Hemat` / `Pas` / `Overbudget`), serta aksi hapus transaksi dengan
/// dialog konfirmasi.
///
/// Mengikuti arsitektur wajib `Screen -> Provider -> Repository`:
/// tidak mengimpor `sqflite` maupun `supabase_flutter` secara langsung.
class BudgetHistoryScreen extends StatefulWidget {
  const BudgetHistoryScreen({super.key});

  @override
  State<BudgetHistoryScreen> createState() => _BudgetHistoryScreenState();
}

class _BudgetHistoryScreenState extends State<BudgetHistoryScreen> {
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();

  String? _localDateRangeError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final provider = context.read<BudgetProvider>();
      _startDateController.text = provider.historyStartDate ?? '';
      _endDateController.text = provider.historyEndDate ?? '';
      provider.loadBudgetHistory(useCurrentFilter: true);
    });
  }

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStartDate}) async {
    final provider = context.read<BudgetProvider>();
    final controller = isStartDate ? _startDateController : _endDateController;
    final initialDate =
        BudgetFormatter.tryParseIsoDate(controller.text) ?? provider.today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
      helpText: isStartDate ? 'Pilih Tanggal Mulai' : 'Pilih Tanggal Akhir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      controller.text = BudgetFormatter.formatIsoDate(picked);
      _localDateRangeError = null;
    });
    provider.clearHistoryValidationError();
  }

  Future<void> _handleApplyFilter() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<BudgetProvider>();
    final startText = _startDateController.text.trim();
    final endText = _endDateController.text.trim();

    final validationError = provider.validateDateRange(
      startDate: startText.isEmpty ? null : startText,
      endDate: endText.isEmpty ? null : endText,
    );

    if (validationError != null) {
      setState(() {
        _localDateRangeError = validationError;
      });
      return;
    }

    setState(() {
      _localDateRangeError = null;
    });

    await provider.loadBudgetHistory(
      startDate: startText.isEmpty ? null : startText,
      endDate: endText.isEmpty ? null : endText,
    );
  }

  Future<void> _handleResetFilter() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _startDateController.clear();
      _endDateController.clear();
      _localDateRangeError = null;
    });
    await context.read<BudgetProvider>().resetHistoryFilter();
  }

  Future<void> _applyQuickPreset({
    required String? startDate,
    required String? endDate,
  }) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _startDateController.text = startDate ?? '';
      _endDateController.text = endDate ?? '';
      _localDateRangeError = null;
    });
    await context.read<BudgetProvider>().loadBudgetHistory(
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<void> _handleOpenAddExpense({String? budgetDate}) async {
    try {
      await Navigator.of(context).pushNamed(
        BudgetRoutes.addExpense,
        arguments: <String, dynamic>{
          'budgetDate': ?budgetDate,
        },
      );
      if (mounted) {
        await context.read<BudgetProvider>().loadBudgetHistory(
          useCurrentFilter: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar(
          'Halaman Catat Pengeluaran (${BudgetRoutes.addExpense}) belum terhubung di navigasi utama.',
          backgroundColor: AppTheme.textPrimaryColor,
        );
      }
    }
  }

  Future<void> _confirmAndDeleteExpense(DailyExpense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
          title: Row(
            children: <Widget>[
              const Icon(
                Icons.delete_outline_rounded,
                color: AppTheme.secondaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hapus Transaksi?',
                  style: textTheme.titleMedium,
                ),
              ),
            ],
          ),
          content: Text(
            'Yakin ingin menghapus "${expense.menuName}" di '
            '${expense.warungName} sebesar '
            '${BudgetFormatter.formatRupiah(expense.amount)}?\n\n'
            'Total pengeluaran, sisa saldo, dan status rekap tanggal '
            '${BudgetFormatter.formatDisplayDateFromIso(expense.budgetDate)} '
            'akan langsung dihitung ulang.',
            style: textTheme.bodyMedium,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                foregroundColor: AppTheme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final provider = context.read<BudgetProvider>();
    final isSuccess = await provider.deleteHistoryExpense(expense: expense);

    if (!mounted) {
      return;
    }

    if (isSuccess) {
      _showSnackBar(
        'Transaksi "${expense.menuName}" dihapus. Rekap saldo berhasil diperbarui.',
        backgroundColor: AppTheme.accentColor,
      );
    } else {
      _showSnackBar(
        provider.errorMessage ??
            'Gagal menghapus transaksi. Silakan coba lagi.',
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

  Color _statusColor(DailyRecapStatus status) {
    switch (status) {
      case DailyRecapStatus.hemat:
        return AppTheme.accentColor;
      case DailyRecapStatus.pas:
        return AppTheme.primaryColor;
      case DailyRecapStatus.overbudget:
        return AppTheme.secondaryColor;
      case DailyRecapStatus.belumDiatur:
        return AppTheme.textPrimaryColor;
    }
  }

  IconData _statusIcon(DailyRecapStatus status) {
    switch (status) {
      case DailyRecapStatus.hemat:
        return Icons.verified_outlined;
      case DailyRecapStatus.pas:
        return Icons.check_circle_outline_rounded;
      case DailyRecapStatus.overbudget:
        return Icons.warning_amber_rounded;
      case DailyRecapStatus.belumDiatur:
        return Icons.info_outline_rounded;
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Riwayat & Rekap Saldo'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Catat Pengeluaran',
            onPressed: () => _handleOpenAddExpense(),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Consumer<BudgetProvider>(
        builder: (BuildContext context, BudgetProvider provider, Widget? child) {
          final recaps = provider.historyRecaps;
          final validationMessage =
              _localDateRangeError ?? provider.historyValidationError;
          final showInitialLoading =
              provider.isLoadingHistory && recaps.isEmpty;

          return RefreshIndicator(
            color: AppTheme.primaryColor,
            backgroundColor: AppTheme.cardColor,
            onRefresh: () => provider.loadBudgetHistory(useCurrentFilter: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildFilterCard(
                    textTheme: textTheme,
                    provider: provider,
                    validationMessage: validationMessage,
                  ),
                  const SizedBox(height: 16),
                  if (provider.errorMessage != null) ...<Widget>[
                    _buildErrorBanner(
                      textTheme: textTheme,
                      message: provider.errorMessage!,
                      isBusy: provider.isBusy,
                      onRetry: () => provider.loadBudgetHistory(
                        useCurrentFilter: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (showInitialLoading)
                    _buildLoadingCard(textTheme)
                  else if (recaps.isEmpty)
                    _buildEmptyStateCard(
                      textTheme: textTheme,
                      provider: provider,
                    )
                  else ...<Widget>[
                    _buildPeriodOverviewCard(
                      textTheme: textTheme,
                      provider: provider,
                      dayCount: recaps.length,
                    ),
                    const SizedBox(height: 16),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recaps.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (BuildContext context, int index) {
                        return _buildRecapCard(
                          textTheme: textTheme,
                          provider: provider,
                          recap: recaps[index],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
    required String? validationMessage,
  }) {
    final today = provider.today;
    final todayIso = BudgetFormatter.formatIsoDate(today);
    final sevenDaysAgoIso = BudgetFormatter.formatIsoDate(
      today.subtract(const Duration(days: 6)),
    );
    final startOfMonthIso = BudgetFormatter.formatIsoDate(
      DateTime(today.year, today.month, 1),
    );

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
                const Icon(
                  Icons.date_range_outlined,
                  color: AppTheme.primaryColor,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Filter Rentang Tanggal',
                    style: textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
                        size: 14,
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: !provider.hasActiveHistoryFilter,
                  selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                  backgroundColor: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  onSelected: provider.isLoadingHistory
                      ? null
                      : (_) => _handleResetFilter(),
                ),
                ChoiceChip(
                  label: const Text('Hari Ini'),
                  selected:
                      provider.historyStartDate == todayIso &&
                      provider.historyEndDate == todayIso,
                  selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                  backgroundColor: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  onSelected: provider.isLoadingHistory
                      ? null
                      : (_) => _applyQuickPreset(
                          startDate: todayIso,
                          endDate: todayIso,
                        ),
                ),
                ChoiceChip(
                  label: const Text('7 Hari Terakhir'),
                  selected:
                      provider.historyStartDate == sevenDaysAgoIso &&
                      provider.historyEndDate == todayIso,
                  selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                  backgroundColor: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  onSelected: provider.isLoadingHistory
                      ? null
                      : (_) => _applyQuickPreset(
                          startDate: sevenDaysAgoIso,
                          endDate: todayIso,
                        ),
                ),
                ChoiceChip(
                  label: const Text('Bulan Ini'),
                  selected:
                      provider.historyStartDate == startOfMonthIso &&
                      provider.historyEndDate == todayIso,
                  selectedColor: AppTheme.primaryColor.withValues(alpha: 0.22),
                  backgroundColor: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  onSelected: provider.isLoadingHistory
                      ? null
                      : (_) => _applyQuickPreset(
                          startDate: startOfMonthIso,
                          endDate: todayIso,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    key: const Key('history_start_date_input'),
                    controller: _startDateController,
                    enabled: !provider.isLoadingHistory,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) {
                      if (_localDateRangeError != null ||
                          provider.historyValidationError != null) {
                        setState(() {
                          _localDateRangeError = null;
                        });
                        provider.clearHistoryValidationError();
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Tanggal Mulai',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        tooltip: 'Pilih Tanggal Mulai',
                        onPressed: provider.isLoadingHistory
                            ? null
                            : () => _pickDate(isStartDate: true),
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: const Key('history_end_date_input'),
                    controller: _endDateController,
                    enabled: !provider.isLoadingHistory,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) {
                      if (_localDateRangeError != null ||
                          provider.historyValidationError != null) {
                        setState(() {
                          _localDateRangeError = null;
                        });
                        provider.clearHistoryValidationError();
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Tanggal Akhir',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        tooltip: 'Pilih Tanggal Akhir',
                        onPressed: provider.isLoadingHistory
                            ? null
                            : () => _pickDate(isStartDate: false),
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (validationMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                key: const Key('history_date_validation_error'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppTheme.secondaryColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        validationMessage,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    key: const Key('history_apply_filter_button'),
                    onPressed:
                        provider.isLoadingHistory ? null : _handleApplyFilter,
                    icon: provider.isLoadingHistory
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.cardColor,
                            ),
                          )
                        : const Icon(Icons.filter_alt_outlined, size: 20),
                    label: Text(
                      provider.isLoadingHistory
                          ? 'Memuat...'
                          : 'Terapkan Filter',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('history_reset_filter_button'),
                    onPressed:
                        provider.isLoadingHistory ? null : _handleResetFilter,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimaryColor,
                      side: BorderSide(
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.25),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.defaultRadius,
                        ),
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
              ],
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          children: <Widget>[
            const CircularProgressIndicator(color: AppTheme.primaryColor),
            const SizedBox(height: 14),
            Text(
              'Memuat riwayat saldo harian...',
              style: textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Menggabungkan data anggaran dan catatan makan dari SQLite lokal.',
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

  Widget _buildEmptyStateCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
  }) {
    final isFiltered = provider.hasActiveHistoryFilter;

    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_toggle_off_rounded,
                size: 36,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isFiltered
                  ? 'Tidak Ada Riwayat pada Rentang Tanggal Ini'
                  : 'Belum Ada Riwayat Saldo Harian',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isFiltered
                  ? 'Coba perluas rentang tanggal atau tekan Reset untuk melihat '
                      'seluruh riwayat saldo yang tersimpan offline.'
                  : 'Mulai atur saldo makan harian di Kalkulator Saldo atau '
                      'catat pengeluaran pertamamu agar rekap harian muncul di sini.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (isFiltered)
              OutlinedButton.icon(
                onPressed: _handleResetFilter,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset Filter Tanggal'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => _handleOpenAddExpense(),
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: const Text('Catat Pengeluaran Sekarang'),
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
                    'Gagal Memproses Riwayat Lokal',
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

  Widget _buildPeriodOverviewCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
    required int dayCount,
  }) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Ringkasan Periode ($dayCount hari tercatat)',
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Total Anggaran',
                    value: BudgetFormatter.formatRupiah(
                      provider.historyTotalBudget,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Total Pengeluaran',
                    value: BudgetFormatter.formatRupiah(
                      provider.historyTotalSpent,
                    ),
                    valueColor: provider.historyOverbudgetDays > 0
                        ? AppTheme.secondaryColor
                        : AppTheme.accentColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecapCard({
    required TextTheme textTheme,
    required BudgetProvider provider,
    required DailyBudgetRecap recap,
  }) {
    final badgeColor = _statusColor(recap.status);
    final remaining = recap.remainingBalance;

    return Card(
      key: Key('history_recap_card_${recap.budgetDate}'),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        BudgetFormatter.formatDisplayDateFromIso(
                          recap.budgetDate,
                        ),
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${recap.expenses.length} transaksi • '
                        '${recap.mainMealCount}x makan utama, '
                        '${recap.snackCount}x jajan',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimaryColor.withValues(
                            alpha: 0.72,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  key: Key('recap_status_badge_${recap.budgetDate}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        _statusIcon(recap.status),
                        size: 15,
                        color: badgeColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        recap.statusLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Total Anggaran',
                    value: recap.totalBudget != null
                        ? BudgetFormatter.formatRupiah(recap.totalBudget!)
                        : 'Belum diatur',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Total Pengeluaran',
                    value: BudgetFormatter.formatRupiah(recap.totalExpense),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Sisa Saldo',
                    value: remaining != null
                        ? BudgetFormatter.formatRupiah(remaining)
                        : '-',
                    valueColor: remaining != null ? badgeColor : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HistoryMetricTile(
                    label: 'Sisa Target Makan',
                    value: recap.mealTarget != null
                        ? '${recap.remainingMealTarget}/${recap.mealTarget}x'
                        : '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Rincian Pengeluaran',
                    style: textTheme.titleSmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: provider.isDeletingExpense
                      ? null
                      : () => _handleOpenAddExpense(
                          budgetDate: recap.budgetDate,
                        ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Catat'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (recap.expenses.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Text(
                  'Belum ada transaksi pengeluaran tercatat pada tanggal ini.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recap.expenses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int index) {
                  final expense = recap.expenses[index];
                  final isDeletingThis =
                      expense.id != null &&
                      provider.deletingExpenseId == expense.id;
                  return _HistoryExpenseRow(
                    expense: expense,
                    icon: _iconForSession(expense.mealSession),
                    isDeleting: isDeletingThis,
                    disableDelete: provider.isDeletingExpense,
                    onDelete: () => _confirmAndDeleteExpense(expense),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryMetricTile extends StatelessWidget {
  const _HistoryMetricTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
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

class _HistoryExpenseRow extends StatelessWidget {
  const _HistoryExpenseRow({
    required this.expense,
    required this.icon,
    required this.isDeleting,
    required this.disableDelete,
    required this.onDelete,
  });

  final DailyExpense expense;
  final IconData icon;
  final bool isDeleting;
  final bool disableDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badgeColor =
        expense.isSnackSession ? AppTheme.primaryColor : AppTheme.accentColor;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Icon(icon, size: 18, color: badgeColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      expense.mealSession,
                      style: textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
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
                const SizedBox(height: 3),
                Text(expense.menuName, style: textTheme.titleSmall),
                Text(
                  expense.warungName,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                  ),
                ),
                if (expense.note != null && expense.note!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'Catatan: ${expense.note!}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.68),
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
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              if (isDeleting)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.secondaryColor,
                  ),
                )
              else
                IconButton(
                  key: Key('delete_expense_${expense.id ?? 0}'),
                  tooltip: 'Hapus Transaksi',
                  onPressed: disableDelete ? null : onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTheme.secondaryColor,
                    size: 20,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
