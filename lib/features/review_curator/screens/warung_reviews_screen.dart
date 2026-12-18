import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../data/review_curator_repository.dart';
import '../providers/review_curator_provider.dart';
import 'write_review_screen.dart';

/// Screen 14 (`TASK-14`): Daftar Ulasan Warung.
///
/// Menampilkan seluruh ulasan anak kos pada warung tertentu lengkap dengan
/// ringkasan skor 1–10, badge label rasa & ukuran porsi, filter urutan
/// (`Terbaru`, `Skor Tertinggi`, `Skor Terendah`), serta aksi Edit/Hapus
/// khusus untuk ulasan milik pengguna sendiri.
class WarungReviewsScreen extends StatefulWidget {
  const WarungReviewsScreen({
    super.key,
    this.warungId,
    this.warungName,
    this.onNavigateToWriteReview,
  });

  /// ID warung yang ulasannya akan ditampilkan (bisa juga lewat route arguments).
  final String? warungId;

  /// Nama warung yang ditampilkan pada header (bisa juga lewat route arguments).
  final String? warungName;

  /// Callback opsional untuk navigasi ke Screen 13 (`/write-review`) saat integrasi/test.
  final Future<void> Function(String warungId, String warungName)?
      onNavigateToWriteReview;

  @override
  State<WarungReviewsScreen> createState() => _WarungReviewsScreenState();
}

class _WarungReviewsScreenState extends State<WarungReviewsScreen> {
  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  bool _routeInitialized = false;
  String _resolvedWarungId = '';
  String _resolvedWarungName = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeInitialized) {
      return;
    }
    _routeInitialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    final routeMap = args is Map ? args : null;

    final argWarungId = routeMap?['warungId']?.toString();
    final argWarungName = routeMap?['warungName']?.toString();

    _resolvedWarungId = (widget.warungId ?? argWarungId ?? '').trim();
    final candidateName = (widget.warungName ?? argWarungName ?? '').trim();
    _resolvedWarungName =
        candidateName.isEmpty ? 'Warung Pilihan' : candidateName;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _loadReviews();
    });
  }

  Future<void> _loadReviews() async {
    await context.read<ReviewCuratorProvider>().loadWarungReviews(
          warungId: _resolvedWarungId,
          warungName: _resolvedWarungName,
        );
  }

  Future<void> _handleSortSelected(ReviewSortOrder order) async {
    final provider = context.read<ReviewCuratorProvider>();
    if (provider.isLoadingReviews || provider.isDeletingReview) {
      return;
    }
    await provider.changeSortOrder(order);
    if (!mounted) {
      return;
    }
    final validationError = provider.sortValidationError;
    if (validationError != null) {
      _showFeedbackSnackBar(validationError, isError: true);
    }
  }

  Future<void> _openWriteOrEditReview() async {
    if (_resolvedWarungId.isEmpty) {
      _showFeedbackSnackBar('ID warung tidak valid.', isError: true);
      return;
    }

    if (widget.onNavigateToWriteReview != null) {
      await widget.onNavigateToWriteReview!(
        _resolvedWarungId,
        _resolvedWarungName,
      );
    } else {
      try {
        await Navigator.of(context).pushNamed(
          '/write-review',
          arguments: <String, dynamic>{
            'warungId': _resolvedWarungId,
            'warungName': _resolvedWarungName,
          },
        );
      } on FlutterError {
        if (!mounted) {
          return;
        }
        await Navigator.of(context).push<WarungReview>(
          MaterialPageRoute<WarungReview>(
            builder: (_) => WriteReviewScreen(
              warungId: _resolvedWarungId,
              warungName: _resolvedWarungName,
            ),
          ),
        );
      }
    }

    if (!mounted) {
      return;
    }
    await _loadReviews();
  }

  Future<void> _confirmAndDeleteReview(WarungReview review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTextTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppTheme.secondaryColor,
            size: 36,
          ),
          title: Text(
            'Hapus Ulasan?',
            style: dialogTextTheme.titleMedium,
          ),
          content: Text(
            'Ulasanmu pada $_resolvedWarungName akan dihapus secara permanen. Lanjutkan?',
            style: dialogTextTheme.bodyMedium,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textPrimaryColor,
              ),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                foregroundColor: AppTheme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    await _executeDeleteReview(review);
  }

  Future<void> _executeDeleteReview(WarungReview review) async {
    final provider = context.read<ReviewCuratorProvider>();
    final success = await provider.deleteOwnReview(review);
    if (!mounted) {
      return;
    }

    if (success) {
      _showFeedbackSnackBar(
        provider.reviewsActionMessage ?? 'Ulasanmu berhasil dihapus.',
        isError: false,
      );
      return;
    }

    final errorMessage = provider.deleteErrorMessage ??
        'Gagal menghapus ulasan. Silakan coba lagi.';
    _showFeedbackSnackBar(
      errorMessage,
      isError: true,
      onRetry: () => _executeDeleteReview(review),
    );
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

  Color _tasteColorForScore(int score) {
    if (score >= 9) {
      return AppTheme.accentColor;
    }
    if (score >= 6) {
      return AppTheme.primaryColor;
    }
    return AppTheme.secondaryColor;
  }

  IconData _sortIcon(ReviewSortOrder order) {
    switch (order) {
      case ReviewSortOrder.newest:
        return Icons.schedule_rounded;
      case ReviewSortOrder.highestScore:
        return Icons.arrow_upward_rounded;
      case ReviewSortOrder.lowestScore:
        return Icons.arrow_downward_rounded;
    }
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) {
      return 'Baru saja';
    }
    final local = dateTime.toLocal();
    final month = _monthNames[local.month - 1];
    return '${local.day} $month ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewCuratorProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Daftar Ulasan Warung'),
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Kembali',
                onPressed: provider.isDeletingReview
                    ? null
                    : () => Navigator.of(context).pop(),
              )
            : null,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang Ulasan',
            onPressed: (provider.isLoadingReviews ||
                    provider.isDeletingReview ||
                    _resolvedWarungId.isEmpty)
                ? null
                : _loadReviews,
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
    if (provider.isLoadingReviews && provider.reviews.isEmpty) {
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
                    'Memuat ulasan anak kos...',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mengambil skor rasa & ukuran porsi untuk $_resolvedWarungName.',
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

    if (provider.reviewsErrorMessage != null && provider.reviews.isEmpty) {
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
                    size: 56,
                    color: AppTheme.secondaryColor,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Gagal Memuat Daftar Ulasan',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.reviewsErrorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  if (_resolvedWarungId.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loadReviews,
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

    final reviews = provider.reviews;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _loadReviews,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildSummaryCard(provider, textTheme),
          const SizedBox(height: 14),
          _buildSortFilterCard(provider, textTheme),
          if (provider.reviewsErrorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildInlineErrorBanner(
              title: 'Gagal Menyegarkan Ulasan',
              message: provider.reviewsErrorMessage!,
              onRetry: _loadReviews,
              textTheme: textTheme,
            ),
          ],
          if (provider.deleteErrorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildInlineErrorBanner(
              title: 'Penghapusan Ulasan Ditolak / Gagal',
              message: provider.deleteErrorMessage!,
              onRetry: null,
              textTheme: textTheme,
            ),
          ],
          if (provider.isLoadingReviews) ...<Widget>[
            const SizedBox(height: 12),
            const LinearProgressIndicator(
              color: AppTheme.primaryColor,
              backgroundColor: AppTheme.cardColor,
            ),
          ],
          const SizedBox(height: 14),
          if (reviews.isEmpty)
            _buildEmptyStateCard(textTheme)
          else
            ...reviews.map(
              (review) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildReviewCard(provider, review, textTheme),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    final avg = provider.averageReviewScore;
    final avgLabel = provider.averageReviewTasteLabel;
    final dominantPortion = provider.dominantPortionSize;
    final count = provider.reviewCount;

    final avgColor = avg == null
        ? AppTheme.textPrimaryColor
        : _tasteColorForScore(avg.round().clamp(1, 10));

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
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.16),
                    borderRadius:
                        BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        provider.reviewsWarungName.isNotEmpty
                            ? provider.reviewsWarungName
                            : _resolvedWarungName,
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        '$count ulasan anak kos',
                        style: textTheme.bodySmall?.copyWith(
                          color:
                              AppTheme.textPrimaryColor.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: avg == null
                  ? Row(
                      children: <Widget>[
                        Icon(
                          Icons.star_outline_rounded,
                          color:
                              AppTheme.textPrimaryColor.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Belum ada skor rata-rata untuk warung ini.',
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    )
                  : Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.star_rounded,
                              color: avgColor,
                              size: 26,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${avg.toStringAsFixed(1)} / 10',
                              style: textTheme.titleLarge?.copyWith(
                                color: avgColor,
                              ),
                            ),
                          ],
                        ),
                        if (avgLabel != null)
                          _buildTagBadge(
                            label: avgLabel,
                            color: avgColor,
                            filled: true,
                            textTheme: textTheme,
                          ),
                        if (dominantPortion != null)
                          _buildTagBadge(
                            icon: Icons.restaurant_rounded,
                            label: dominantPortion,
                            color: AppTheme.textPrimaryColor,
                            filled: false,
                            textTheme: textTheme,
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    provider.isDeletingReview ? null : _openWriteOrEditReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: AppTheme.cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  ),
                ),
                icon: Icon(
                  provider.hasUserReviewed
                      ? Icons.edit_rounded
                      : Icons.rate_review_rounded,
                ),
                label: Text(
                  provider.hasUserReviewed
                      ? 'Perbarui Ulasanku'
                      : 'Tulis Ulasan',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortFilterCard(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.sort_rounded,
                  size: 20,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  'Urutkan Ulasan',
                  style: textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ReviewSortOrder.values.map((order) {
                final isSelected = provider.sortOrder == order;
                return ChoiceChip(
                  selected: isSelected,
                  showCheckmark: false,
                  avatar: Icon(
                    _sortIcon(order),
                    size: 16,
                    color: isSelected
                        ? AppTheme.cardColor
                        : AppTheme.textPrimaryColor,
                  ),
                  label: Text(order.label),
                  labelStyle: textTheme.labelMedium?.copyWith(
                    color: isSelected
                        ? AppTheme.cardColor
                        : AppTheme.textPrimaryColor,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  selectedColor: AppTheme.primaryColor,
                  backgroundColor: AppTheme.backgroundColor,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppTheme.defaultRadius),
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimaryColor.withValues(alpha: 0.16),
                    ),
                  ),
                  onSelected: (provider.isLoadingReviews ||
                          provider.isDeletingReview)
                      ? null
                      : (_) => _handleSortSelected(order),
                );
              }).toList(growable: false),
            ),
            if (provider.sortValidationError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                provider.sortValidationError!,
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInlineErrorBanner({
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

  Widget _buildEmptyStateCard(TextTheme textTheme) {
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
                color: AppTheme.primaryColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.rate_review_outlined,
                size: 44,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada ulasan anak kos untuk warung ini',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Jadilah yang pertama membagikan skor rasa 1–10 dan ukuran porsi agar anak kos lain tidak salah pilih.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openWriteOrEditReview,
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Tulis Ulasan Pertama'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(
    ReviewCuratorProvider provider,
    WarungReview review,
    TextTheme textTheme,
  ) {
    final isOwn = provider.isOwnReview(review);
    final isDeletingThis = provider.deletingReviewId == review.id;
    final tasteColor = _tasteColorForScore(review.score);
    final displayName = (review.reviewerName != null &&
            review.reviewerName!.trim().isNotEmpty)
        ? review.reviewerName!.trim()
        : (isOwn ? 'Kamu (Anak Kos)' : 'Anak Kos');

    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        side: isOwn
            ? BorderSide(
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
                width: 1.2,
              )
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isOwn
                      ? AppTheme.primaryColor.withValues(alpha: 0.18)
                      : AppTheme.backgroundColor,
                  child: Icon(
                    isOwn
                        ? Icons.person_rounded
                        : Icons.person_outline_rounded,
                    color: isOwn
                        ? AppTheme.primaryColor
                        : AppTheme.textPrimaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              displayName,
                              style: textTheme.titleSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isOwn) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.defaultRadius,
                                ),
                              ),
                              child: Text(
                                'Ulasanmu',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(review.createdAt),
                        style: textTheme.labelSmall?.copyWith(
                          color:
                              AppTheme.textPrimaryColor.withValues(alpha: 0.65),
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
                _buildTagBadge(
                  icon: Icons.star_rounded,
                  label: '${review.score}/10 • ${review.tasteLabel}',
                  color: tasteColor,
                  filled: true,
                  textTheme: textTheme,
                ),
                _buildTagBadge(
                  icon: Icons.restaurant_rounded,
                  label: review.portionSize.isEmpty
                      ? 'Porsi belum tercantum'
                      : review.portionSize,
                  color: AppTheme.textPrimaryColor,
                  filled: false,
                  textTheme: textTheme,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              review.comment,
              style: textTheme.bodyMedium,
            ),
            if (isOwn) ...<Widget>[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.12),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton.icon(
                    onPressed: (provider.isDeletingReview ||
                            provider.isLoadingReviews)
                        ? null
                        : _openWriteOrEditReview,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: 8),
                  if (isDeletingThis)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppTheme.secondaryColor,
                        ),
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: (provider.isDeletingReview ||
                              provider.isLoadingReviews)
                          ? null
                          : () => _confirmAndDeleteReview(review),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.secondaryColor,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTagBadge({
    IconData? icon,
    required String label,
    required Color color,
    required bool filled,
    required TextTheme textTheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? color : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        border: filled
            ? null
            : Border.all(
                color: color.withValues(alpha: 0.2),
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: 15,
              color: filled ? AppTheme.cardColor : color,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: filled ? AppTheme.cardColor : color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
