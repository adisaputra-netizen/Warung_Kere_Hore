import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/warung_submit_repository.dart';
import '../providers/warung_submit_provider.dart';

class WarungDraftStatusScreen extends StatefulWidget {
  const WarungDraftStatusScreen({super.key});

  @override
  State<WarungDraftStatusScreen> createState() =>
      _WarungDraftStatusScreenState();
}

class _WarungDraftStatusScreenState extends State<WarungDraftStatusScreen> {
  static const String _warungFormRoute = '/warung-form';
  final _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<WarungSubmitProvider>().loadDraftStatus();
      }
    });
  }

  Future<void> _refresh() =>
      context.read<WarungSubmitProvider>().loadDraftStatus();

  Future<void> _syncDraft(
    WarungSubmitProvider provider,
    WarungOfflineDraft draft,
  ) async {
    final success = await provider.syncOfflineDraft(draft.id);
    if (!mounted) {
      return;
    }
    _showMessage(
      success
          ? provider.draftStatusMessage ?? 'Draft berhasil disinkronkan.'
          : provider.lastSyncError ??
                draft.lastSyncError ??
                'Draft belum berhasil disinkronkan.',
    );
  }

  Future<void> _confirmDelete(
    WarungSubmitProvider provider,
    WarungOfflineDraft draft,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus draft?'),
        content: Text('Draft "${draft.name}" akan dihapus dari perangkat.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) {
      return;
    }

    final success = await provider.deleteOfflineDraft(draft.id);
    if (mounted) {
      _showMessage(
        success
            ? provider.draftStatusMessage ?? 'Draft berhasil dihapus.'
            : provider.draftActionErrorMessage ?? 'Draft belum dapat dihapus.',
      );
    }
  }

  Future<void> _editDraft(WarungOfflineDraft draft) async {
    await _openWarungForm(
      context,
      argumentKey: 'initialDraft',
      argumentValue: draft.toFormArguments(),
    );
  }

  Future<void> _resubmit(WarungSubmissionHistory submission) async {
    await _openWarungForm(
      context,
      argumentKey: 'resubmitWarung',
      argumentValue: submission.toResubmitArguments(),
    );
  }

  Future<void> _openWarungForm(
    BuildContext context, {
    required String argumentKey,
    required Map<String, dynamic> argumentValue,
  }) async {
    try {
      await Navigator.of(context).pushNamed<void>(
        _warungFormRoute,
        arguments: <String, dynamic>{argumentKey: argumentValue},
      );
    } on FlutterError {
      if (mounted) {
        _showMessage(
          'Form warung belum tersedia. Silakan kembali dan coba lagi nanti.',
        );
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WarungSubmitProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Draft & Pengajuan'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: provider.isLoadingDraftStatus ? null : _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            tabs: <Widget>[
              Tab(icon: Icon(Icons.save_outlined), text: 'Draft Offline'),
              Tab(icon: Icon(Icons.assignment_outlined), text: 'Riwayat'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              if (provider.isLoadingDraftStatus)
                const LinearProgressIndicator(),
              Expanded(
                child: TabBarView(
                  children: <Widget>[
                    _buildDraftTab(provider),
                    _buildHistoryTab(provider),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDraftTab(WarungSubmitProvider provider) {
    if (provider.isLoadingDraftStatus && provider.offlineDrafts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.draftsErrorMessage != null && provider.offlineDrafts.isEmpty) {
      return _LoadErrorPanel(
        message: provider.draftsErrorMessage!,
        onRetry: _refresh,
      );
    }
    if (provider.offlineDrafts.isEmpty) {
      return const _EmptyPanel(
        icon: Icons.drafts_outlined,
        title: 'Belum ada draft offline',
        message: 'Draft warung yang disimpan di perangkat akan muncul di sini.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (provider.draftsErrorMessage != null) ...<Widget>[
          _StatusMessageCard(
            message: provider.draftsErrorMessage!,
            isError: true,
          ),
          const SizedBox(height: 12),
        ],
        if (provider.lastSyncError != null &&
            !provider.offlineDrafts.any(
              (draft) => draft.lastSyncError == provider.lastSyncError,
            )) ...<Widget>[
          _StatusMessageCard(message: provider.lastSyncError!, isError: true),
          const SizedBox(height: 12),
        ],
        for (final draft in provider.offlineDrafts) ...<Widget>[
          _buildDraftCard(provider, draft),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildDraftCard(
    WarungSubmitProvider provider,
    WarungOfflineDraft draft,
  ) {
    final theme = Theme.of(context);
    final isSyncing = provider.syncingDraftId == draft.id;
    final isDeleting = provider.deletingDraftId == draft.id;
    final isBusy =
        provider.syncingDraftId != null || provider.deletingDraftId != null;
    final menuPrices = draft.menus
        .map((menu) => menu.price)
        .where((price) => price > 0)
        .toList(growable: false);
    final priceRange = menuPrices.isEmpty
        ? 'Harga menu belum tersedia'
        : '${_rupiahFormat.format(menuPrices.reduce((a, b) => a < b ? a : b))} – '
              '${_rupiahFormat.format(menuPrices.reduce((a, b) => a > b ? a : b))}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    draft.name.trim().isEmpty ? 'Draft tanpa nama' : draft.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                _HalalChip(halalStatus: draft.halalStatus),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${draft.menus.length} menu • $priceRange',
              style: theme.textTheme.bodyMedium,
            ),
            if (draft.addressLandmark.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(draft.addressLandmark, style: theme.textTheme.bodySmall),
            ],
            if (draft.updatedAt != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                'Diperbarui ${_dateFormat.format(draft.updatedAt!.toLocal())}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (draft.lastSyncError != null) ...<Widget>[
              const SizedBox(height: 12),
              _StatusMessageCard(message: draft.lastSyncError!, isError: true),
            ],
            if (draft.validationError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                draft.validationError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.secondaryColor,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: isBusy ? null : () => _syncDraft(provider, draft),
                  icon: isSyncing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: Text(isSyncing ? 'Menyinkronkan' : 'Sinkronkan'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : () => _editDraft(draft),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: isBusy
                      ? null
                      : () => _confirmDelete(provider, draft),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(isDeleting ? 'Menghapus' : 'Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab(WarungSubmitProvider provider) {
    if (provider.isLoadingDraftStatus && provider.submissionHistory.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.historyErrorMessage != null &&
        provider.submissionHistory.isEmpty) {
      return _LoadErrorPanel(
        message: provider.historyErrorMessage!,
        onRetry: _refresh,
      );
    }
    if (provider.submissionHistory.isEmpty) {
      return const _EmptyPanel(
        icon: Icons.history_rounded,
        title: 'Belum ada riwayat pengajuan',
        message:
            'Pengajuan warung yang dikirim ke kurator akan muncul di sini.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount:
          provider.submissionHistory.length +
          (provider.historyErrorMessage == null ? 0 : 1),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (provider.historyErrorMessage != null && index == 0) {
          return _StatusMessageCard(
            message: provider.historyErrorMessage!,
            isError: true,
          );
        }
        final submissionIndex =
            index - (provider.historyErrorMessage == null ? 0 : 1);
        final submission = provider.submissionHistory[submissionIndex];
        return _buildHistoryCard(submission);
      },
    );
  }

  Widget _buildHistoryCard(WarungSubmissionHistory submission) {
    final theme = Theme.of(context);
    final statusColor = switch (submission.status) {
      AppConstants.warungStatusApproved => AppTheme.accentColor,
      AppConstants.warungStatusRejected => AppTheme.secondaryColor,
      _ => AppTheme.primaryColor,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    submission.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    submission.status.isEmpty
                        ? 'STATUS TIDAK DIKETAHUI'
                        : submission.status,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                    ),
                  ),
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                  side: BorderSide.none,
                ),
              ],
            ),
            if (submission.createdAt != null) ...<Widget>[
              Text(
                'Diajukan ${_dateFormat.format(submission.createdAt!.toLocal())}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (submission.curatorNote != null) ...<Widget>[
              const SizedBox(height: 12),
              Text('Catatan kurator', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(submission.curatorNote!, style: theme.textTheme.bodyMedium),
            ],
            if (submission.status ==
                AppConstants.warungStatusRejected) ...<Widget>[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: () => _resubmit(submission),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Ajukan Ulang'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HalalChip extends StatelessWidget {
  const _HalalChip({required this.halalStatus});

  final String halalStatus;

  @override
  Widget build(BuildContext context) {
    final isHalal = halalStatus == AppConstants.halalStatusHalal;
    final color = isHalal ? AppTheme.accentColor : AppTheme.secondaryColor;
    return Chip(
      label: Text(
        isHalal ? 'HALAL' : 'NON-HALAL',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
    );
  }
}

class _StatusMessageCard extends StatelessWidget {
  const _StatusMessageCard({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppTheme.secondaryColor : AppTheme.accentColor;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          isError
              ? Icons.error_outline_rounded
              : Icons.check_circle_outline_rounded,
          color: color,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _LoadErrorPanel extends StatelessWidget {
  const _LoadErrorPanel({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppTheme.secondaryColor,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
