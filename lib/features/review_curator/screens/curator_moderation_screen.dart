import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/review_curator_repository.dart';
import '../providers/review_curator_provider.dart';

/// Screen 15 (`TASK-15`): Dashboard Moderasi Kurator (RLS).
///
/// Layar khusus akun `KURATOR` (dilindungi Supabase RLS) untuk meninjau antrean
/// warung berstatus `PENDING`, memverifikasi/mengoreksi status `HALAL`/`NON_HALAL`
/// (mengunci `NON_HALAL` bila ada menu `Babi`) dan kewajaran harga, lalu
/// mengeksekusi **Approve** (`APPROVED`) atau **Reject** (`REJECTED`) beserta
/// `curator_note` wajib saat menolak.
class CuratorModerationScreen extends StatefulWidget {
  const CuratorModerationScreen({super.key});

  @override
  State<CuratorModerationScreen> createState() =>
      _CuratorModerationScreenState();
}

class _CuratorModerationScreenState extends State<CuratorModerationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _loadQueue();
    });
  }

  Future<void> _loadQueue() async {
    await context.read<ReviewCuratorProvider>().loadModerationQueue();
  }

  void _showFeedbackSnackBar(
    String message, {
    required bool isError,
    VoidCallback? onRetry,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor:
            isError ? AppTheme.secondaryColor : AppTheme.accentColor,
        content: Text(message),
        action: isError && onRetry != null
            ? SnackBarAction(
                label: 'Coba Lagi',
                textColor: AppTheme.cardColor,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewCuratorProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Moderasi Kurator'),
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Kembali',
                onPressed: provider.isModerating
                    ? null
                    : () => Navigator.of(context).pop(),
              )
            : null,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang Antrean',
            onPressed: (provider.isLoadingModeration || provider.isModerating)
                ? null
                : _loadQueue,
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(context, provider, textTheme),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    if (provider.isLoadingModeration && provider.pendingWarungs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            color: AppTheme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Memeriksa akses Kurator & antrean...',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Memuat pengajuan warung berstatus PENDING yang perlu diverifikasi.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (!provider.isCuratorAuthorized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            color: AppTheme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              side: const BorderSide(
                color: AppTheme.secondaryColor,
                width: 1.4,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.gpp_bad_outlined,
                      size: 48,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Akses Moderasi Ditolak (RLS)',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.secondaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.moderationErrorMessage ??
                        'Halaman ini khusus untuk peran KURATOR. Akun MAHASISWA/anak kos tidak diizinkan mengakses atau memodifikasi antrean moderasi.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.85),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loadQueue,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ),
                  if (Navigator.of(context).canPop()) ...<Widget>[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimaryColor,
                          side: BorderSide(
                            color:
                                AppTheme.textPrimaryColor.withValues(alpha: 0.25),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.defaultRadius),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Kembali'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (provider.moderationErrorMessage != null &&
        provider.pendingWarungs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            color: AppTheme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 54,
                    color: AppTheme.secondaryColor,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Gagal Memuat Antrean Moderasi',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.moderationErrorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loadQueue,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pendingWarungs = provider.pendingWarungs;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _loadQueue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildQueueHeaderCard(pendingWarungs.length, textTheme),
          if (provider.moderationErrorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildErrorBanner(
              title: 'Kendala Memuat Antrean',
              message: provider.moderationErrorMessage!,
              onRetry: _loadQueue,
              textTheme: textTheme,
            ),
          ],
          if (provider.moderationActionError != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildErrorBanner(
              title: 'Keputusan Moderasi Belum Tersimpan',
              message: provider.moderationActionError!,
              onRetry: null,
              textTheme: textTheme,
            ),
          ],
          if (provider.isLoadingModeration) ...<Widget>[
            const SizedBox(height: 12),
            const LinearProgressIndicator(
              color: AppTheme.primaryColor,
              backgroundColor: AppTheme.cardColor,
            ),
          ],
          const SizedBox(height: 14),
          if (pendingWarungs.isEmpty)
            _buildEmptyQueueCard(textTheme)
          else
            ...pendingWarungs.map(
              (warung) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _PendingWarungModerationCard(
                  key: ValueKey<String>(warung.id),
                  warung: warung,
                  onShowFeedback: _showFeedbackSnackBar,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQueueHeaderCard(int pendingCount, TextTheme textTheme) {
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
                color: AppTheme.accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                color: AppTheme.accentColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Antrean Verifikasi Kurator',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$pendingCount pengajuan berstatus PENDING menunggu pemeriksaan Halal, harga, dan patokan kos.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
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

  Widget _buildErrorBanner({
    required String title,
    required String message,
    required VoidCallback? onRetry,
    required TextTheme textTheme,
  }) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        side: const BorderSide(color: AppTheme.secondaryColor, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.secondaryColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(message, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.secondaryColor,
                ),
                child: const Text('Coba Lagi'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyQueueCard(TextTheme textTheme) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_rounded,
                size: 46,
                color: AppTheme.accentColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Antrean Moderasi Bersih',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Seluruh pengajuan warung berstatus PENDING sudah selesai diverifikasi. Tarik ke bawah atau muat ulang untuk mengecek pengajuan baru.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loadQueue,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Muat Ulang Antrean'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingWarungModerationCard extends StatefulWidget {
  const _PendingWarungModerationCard({
    super.key,
    required this.warung,
    required this.onShowFeedback,
  });

  final PendingWarungSubmission warung;
  final void Function(
    String message, {
    required bool isError,
    VoidCallback? onRetry,
  }) onShowFeedback;

  @override
  State<_PendingWarungModerationCard> createState() =>
      _PendingWarungModerationCardState();
}

class _PendingWarungModerationCardState
    extends State<_PendingWarungModerationCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  late final TextEditingController _curatorNoteController;

  bool _requireNoteValidation = false;

  @override
  void initState() {
    super.initState();
    _minPriceController = TextEditingController(
      text: widget.warung.priceMin > 0 ? '${widget.warung.priceMin}' : '',
    );
    _maxPriceController = TextEditingController(
      text: widget.warung.priceMax > 0 ? '${widget.warung.priceMax}' : '',
    );
    _curatorNoteController = TextEditingController(
      text: widget.warung.curatorNote ?? '',
    );
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _curatorNoteController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  Future<void> _handleApprove() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _requireNoteValidation = false;
    });

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      widget.onShowFeedback(
        'Periksa kembali rentang harga sebelum menyetujui warung.',
        isError: true,
      );
      return;
    }

    final provider = context.read<ReviewCuratorProvider>();
    final success = await provider.approveWarung(
      warung: widget.warung,
      minPriceText: _minPriceController.text,
      maxPriceText: _maxPriceController.text,
      curatorNote: _curatorNoteController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      widget.onShowFeedback(
        provider.moderationActionMessage ??
            'Warung "${widget.warung.name}" disetujui (APPROVED).',
        isError: false,
      );
      return;
    }

    widget.onShowFeedback(
      provider.moderationActionError ??
          'Gagal menyetujui warung. Silakan coba lagi.',
      isError: true,
      onRetry: _handleApprove,
    );
  }

  Future<void> _handleReject() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _requireNoteValidation = true;
    });

    // Jalankan validasi ulang setelah _requireNoteValidation aktif.
    final provider = context.read<ReviewCuratorProvider>();
    final noteError = provider.validateCuratorNote(
      _curatorNoteController.text,
      isReject: true,
    );
    final formValid = _formKey.currentState?.validate() ?? false;

    if (noteError != null || !formValid) {
      widget.onShowFeedback(
        noteError ??
            'Lengkapi catatan kurator dan periksa data sebelum menolak pengajuan.',
        isError: true,
      );
      return;
    }

    final success = await provider.rejectWarung(
      warung: widget.warung,
      curatorNote: _curatorNoteController.text,
      minPriceText: _minPriceController.text,
      maxPriceText: _maxPriceController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      widget.onShowFeedback(
        provider.moderationActionMessage ??
            'Pengajuan "${widget.warung.name}" ditolak (REJECTED).',
        isError: false,
      );
      return;
    }

    widget.onShowFeedback(
      provider.moderationActionError ??
          'Gagal menolak pengajuan warung. Silakan coba lagi.',
      isError: true,
      onRetry: _handleReject,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewCuratorProvider>();
    final textTheme = Theme.of(context).textTheme;
    final warung = widget.warung;

    final isProcessingThis = provider.moderatingWarungId == warung.id;
    final isAnyProcessing = provider.isModerating;
    final effectiveHalal = provider.effectiveHalalStatusFor(warung);
    final isHalalLocked = provider.isHalalLockedFor(warung);
    final isHalalSelected = effectiveHalal == AppConstants.halalStatusHalal;

    return Card(
      color: AppTheme.cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildPhotoHeader(warung, isHalalSelected, textTheme),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    warung.name.isEmpty ? 'Warung Tanpa Nama' : warung.name,
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    icon: Icons.location_on_outlined,
                    label: warung.addressLandmark.isEmpty
                        ? 'Patokan alamat kos belum diisi'
                        : warung.addressLandmark,
                    textTheme: textTheme,
                  ),
                  if (warung.latitude != null &&
                      warung.longitude != null) ...<Widget>[
                    const SizedBox(height: 4),
                    _buildInfoRow(
                      icon: Icons.gps_fixed_rounded,
                      label:
                          'GPS: ${warung.latitude!.toStringAsFixed(5)}, ${warung.longitude!.toStringAsFixed(5)}',
                      textTheme: textTheme,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _buildMenusSection(warung, textTheme),
                  const SizedBox(height: 16),
                  _buildHalalVerificationSection(
                    provider: provider,
                    warung: warung,
                    isHalalSelected: isHalalSelected,
                    isHalalLocked: isHalalLocked,
                    isDisabled: isAnyProcessing,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 16),
                  _buildPriceVerificationSection(
                    warung: warung,
                    isDisabled: isAnyProcessing,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 16),
                  _buildCuratorNoteField(
                    provider: provider,
                    isDisabled: isAnyProcessing,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 18),
                  _buildActionButtons(
                    isProcessingThis: isProcessingThis,
                    isAnyProcessing: isAnyProcessing,
                    textTheme: textTheme,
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
    PendingWarungSubmission warung,
    bool isHalalSelected,
    TextTheme textTheme,
  ) {
    final badgeColor =
        isHalalSelected ? AppTheme.accentColor : AppTheme.secondaryColor;
    final badgeLabel = isHalalSelected ? 'HALAL' : 'NON-HALAL';

    return Stack(
      children: <Widget>[
        SizedBox(
          height: 175,
          width: double.infinity,
          child: warung.photoUrl != null
              ? Image.network(
                  warung.photoUrl!,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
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
                  errorBuilder: (context, _, _) =>
                      _buildPhotoPlaceholder(textTheme, isError: true),
                )
              : _buildPhotoPlaceholder(textTheme, isError: false),
        ),
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: 14,
                  color: AppTheme.cardColor,
                ),
                const SizedBox(width: 4),
                Text(
                  warung.status,
                  style: textTheme.labelSmall?.copyWith(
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
              color: badgeColor,
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  isHalalSelected
                      ? Icons.verified_rounded
                      : Icons.warning_amber_rounded,
                  size: 14,
                  color: AppTheme.cardColor,
                ),
                const SizedBox(width: 4),
                Text(
                  badgeLabel,
                  style: textTheme.labelSmall?.copyWith(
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

  Widget _buildPhotoPlaceholder(TextTheme textTheme, {required bool isError}) {
    return Container(
      color: AppTheme.backgroundColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isError
                ? Icons.broken_image_outlined
                : Icons.image_not_supported_outlined,
            size: 40,
            color: AppTheme.textPrimaryColor.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 6),
          Text(
            isError ? 'Foto gagal dimuat' : 'Tidak ada foto warung',
            style: textTheme.bodySmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required TextTheme textTheme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          icon,
          size: 18,
          color: AppTheme.primaryColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.85),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenusSection(
    PendingWarungSubmission warung,
    TextTheme textTheme,
  ) {
    return Container(
      width: double.infinity,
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
              const Icon(
                Icons.restaurant_menu_rounded,
                size: 18,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Daftar Menu Diajukan (${warung.menus.length})',
                style: textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (warung.menus.isEmpty)
            Text(
              'Belum ada daftar menu terlampir.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.7),
              ),
            )
          else
            ...warung.menus.map((menu) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            menu.menuName.isEmpty
                                ? 'Menu Tanpa Nama'
                                : menu.menuName,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${menu.category} • ${menu.foodType}',
                            style: textTheme.labelSmall?.copyWith(
                              color: menu.isPork
                                  ? AppTheme.secondaryColor
                                  : AppTheme.textPrimaryColor
                                      .withValues(alpha: 0.72),
                              fontWeight: menu.isPork
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatRupiah(menu.price),
                      style: textTheme.titleSmall?.copyWith(
                        color: AppTheme.accentColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildHalalVerificationSection({
    required ReviewCuratorProvider provider,
    required PendingWarungSubmission warung,
    required bool isHalalSelected,
    required bool isHalalLocked,
    required bool isDisabled,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'Verifikasi Status Kehalalan',
              style: textTheme.titleSmall,
            ),
            if (isHalalLocked) ...<Widget>[
              const SizedBox(width: 8),
              const Icon(
                Icons.lock_rounded,
                size: 16,
                color: AppTheme.secondaryColor,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _buildHalalOptionButton(
                label: 'Halal',
                icon: Icons.verified_rounded,
                isSelected: isHalalSelected,
                activeColor: AppTheme.accentColor,
                onTap: (isDisabled || isHalalLocked)
                    ? null
                    : () => provider.setDraftHalalStatus(
                          warung,
                          AppConstants.halalStatusHalal,
                        ),
                textTheme: textTheme,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildHalalOptionButton(
                label: 'Non-Halal',
                icon: Icons.warning_amber_rounded,
                isSelected: !isHalalSelected,
                activeColor: AppTheme.secondaryColor,
                onTap: (isDisabled || isHalalLocked)
                    ? null
                    : () => provider.setDraftHalalStatus(
                          warung,
                          AppConstants.halalStatusNonHalal,
                        ),
                textTheme: textTheme,
              ),
            ),
          ],
        ),
        if (isHalalLocked) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              border: Border.all(
                color: AppTheme.secondaryColor.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppTheme.secondaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Terkunci otomatis menjadi NON_HALAL karena warung memiliki menu berjenis Babi.',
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
      ],
    );
  }

  Widget _buildHalalOptionButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback? onTap,
    required TextTheme textTheme,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          border: Border.all(
            color: isSelected
                ? activeColor
                : AppTheme.textPrimaryColor.withValues(alpha: 0.18),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppTheme.cardColor : activeColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: textTheme.titleSmall?.copyWith(
                color: isSelected
                    ? AppTheme.cardColor
                    : AppTheme.textPrimaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceVerificationSection({
    required PendingWarungSubmission warung,
    required bool isDisabled,
    required TextTheme textTheme,
  }) {
    final menuMin = warung.menuMinPrice;
    final menuMax = warung.menuMaxPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Verifikasi Kewajaran Harga (Rp)',
          style: textTheme.titleSmall,
        ),
        if (menuMin != null && menuMax != null) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            'Referensi dari daftar menu: ${_formatRupiah(menuMin)} – ${_formatRupiah(menuMax)}',
            style: textTheme.labelSmall?.copyWith(
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextFormField(
                controller: _minPriceController,
                enabled: !isDisabled,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Harga Min',
                  prefixText: 'Rp',
                ),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Wajib > 0';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _maxPriceController,
                enabled: !isDisabled,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Harga Max',
                  prefixText: 'Rp',
                ),
                validator: (value) {
                  final minVal = int.tryParse(_minPriceController.text.trim());
                  final maxVal = int.tryParse((value ?? '').trim());
                  if (maxVal == null || maxVal <= 0) {
                    return 'Wajib > 0';
                  }
                  if (minVal != null && maxVal < minVal) {
                    return 'Harus >= Min';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCuratorNoteField({
    required ReviewCuratorProvider provider,
    required bool isDisabled,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Catatan Kurator',
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: 2),
        Text(
          'Wajib diisi sebagai alasan perbaikan apabila pengajuan ditolak.',
          style: textTheme.labelSmall?.copyWith(
            color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _curatorNoteController,
          enabled: !isDisabled,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText:
                'Contoh: Foto buram / Harga menu belum wajar / Patokan kos kurang jelas.',
          ),
          validator: (value) => provider.validateCuratorNote(
            value,
            isReject: _requireNoteValidation,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons({
    required bool isProcessingThis,
    required bool isAnyProcessing,
    required TextTheme textTheme,
  }) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isAnyProcessing ? null : _handleReject,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.secondaryColor,
              side: const BorderSide(
                color: AppTheme.secondaryColor,
                width: 1.5,
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
            ),
            icon: isProcessingThis
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppTheme.secondaryColor,
                    ),
                  )
                : const Icon(Icons.close_rounded),
            label: Text(
              isProcessingThis ? 'Memproses...' : 'Tolak',
              style: textTheme.labelLarge?.copyWith(
                color: AppTheme.secondaryColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isAnyProcessing ? null : _handleApprove,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: AppTheme.cardColor,
              disabledBackgroundColor:
                  AppTheme.accentColor.withValues(alpha: 0.55),
              disabledForegroundColor: AppTheme.cardColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
            ),
            icon: isProcessingThis
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppTheme.cardColor,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(
              isProcessingThis ? 'Memproses...' : 'Setujui',
              style: textTheme.labelLarge?.copyWith(
                color: AppTheme.cardColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
