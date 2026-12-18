import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/review_curator_repository.dart';
import '../providers/review_curator_provider.dart';

/// Screen 13 (`TASK-13`): Form Tulis Review Anak Kos (Skor 1-10 & Ukuran Porsi).
///
/// Mematuhi pola `Screen -> Provider -> Repository` tanpa mengimpor atau
/// memanggil Supabase/SQLite secara langsung, serta menerapkan penuh Design
/// System [AppTheme].
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({
    super.key,
    this.warungId,
    this.warungName,
  });

  /// ID warung tujuan ulasan (dapat pula dikirim lewat `ModalRoute` arguments).
  final String? warungId;

  /// Nama warung tujuan ulasan (dapat pula dikirim lewat `ModalRoute` arguments).
  final String? warungName;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _commentController = TextEditingController();

  bool _routeInitialized = false;
  bool _showSelectionValidation = false;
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
      _loadInitialReview();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialReview() async {
    final provider = context.read<ReviewCuratorProvider>();
    await provider.initializeReviewForm(
      warungId: _resolvedWarungId,
      warungName: _resolvedWarungName,
    );

    if (!mounted) {
      return;
    }

    final existing = provider.existingReview;
    if (existing != null) {
      _commentController.text = existing.comment;
    } else {
      _commentController.clear();
    }
    setState(() {
      _showSelectionValidation = false;
    });
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();

    final provider = context.read<ReviewCuratorProvider>();
    final scoreError = provider.validateScore();
    final portionError = provider.validatePortionSize();
    final isFormValid = _formKey.currentState?.validate() ?? false;

    if (scoreError != null || portionError != null || !isFormValid) {
      setState(() {
        _showSelectionValidation = true;
      });
      final message = scoreError ??
          portionError ??
          'Periksa kembali komentar ulasanmu sebelum mengirim.';
      _showFeedbackSnackBar(message, isError: true);
      return;
    }

    final savedReview = await provider.submitReview(
      warungId: _resolvedWarungId,
      comment: _commentController.text,
    );

    if (!mounted) {
      return;
    }

    if (savedReview != null) {
      final successText = provider.successMessage ??
          (provider.isEditMode
              ? 'Ulasan kamu berhasil diperbarui!'
              : 'Ulasan anak kos berhasil dikirim!');
      _showFeedbackSnackBar(successText, isError: false);

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop<WarungReview>(savedReview);
      }
      return;
    }

    final errorMessage = provider.submitErrorMessage ??
        'Gagal menyimpan ulasan. Silakan coba lagi.';
    _showFeedbackSnackBar(
      errorMessage,
      isError: true,
      onRetry: _handleSubmit,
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

  IconData _tasteIconForScore(int score) {
    if (score >= 9) {
      return Icons.sentiment_very_satisfied_rounded;
    }
    if (score >= 6) {
      return Icons.sentiment_satisfied_rounded;
    }
    if (score >= 3) {
      return Icons.sentiment_dissatisfied_rounded;
    }
    return Icons.sentiment_very_dissatisfied_rounded;
  }

  IconData _portionIcon(String portion) {
    switch (portion) {
      case 'Porsi Kuli/Banyak':
        return Icons.rice_bowl_rounded;
      case 'Pas':
        return Icons.restaurant_rounded;
      default:
        return Icons.ramen_dining_outlined;
    }
  }

  String _portionSubtitle(String portion) {
    switch (portion) {
      case 'Porsi Kuli/Banyak':
        return 'Mengenyangkan pol, cocok saat lapar berat';
      case 'Pas':
        return 'Takaran standar makan harian anak kos';
      default:
        return 'Porsi ringan, mungkin perlu tambah nasi/lauk';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewCuratorProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          provider.isEditMode ? 'Perbarui Ulasan' : 'Tulis Review Anak Kos',
        ),
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Kembali',
                onPressed: provider.isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
              )
            : null,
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
    if (provider.isLoadingInitial) {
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
                    'Memeriksa status ulasanmu...',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Menyiapkan form ulasan untuk $_resolvedWarungName.',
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

    if (provider.loadErrorMessage != null) {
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
                    'Gagal Memuat Form Ulasan',
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.loadErrorMessage!,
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
                        onPressed: _loadInitialReview,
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildWarungModeHeader(provider, textTheme),
            const SizedBox(height: 16),
            _buildScoreSelectorCard(provider, textTheme),
            const SizedBox(height: 16),
            _buildPortionSelectorCard(provider, textTheme),
            const SizedBox(height: 16),
            _buildCommentCard(provider, textTheme),
            if (provider.submitErrorMessage != null) ...<Widget>[
              const SizedBox(height: 16),
              _buildSubmitErrorBanner(provider.submitErrorMessage!, textTheme),
            ],
            const SizedBox(height: 20),
            _buildSubmitButton(provider, textTheme),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildWarungModeHeader(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    final isEdit = provider.isEditMode;
    final badgeColor = isEdit ? AppTheme.primaryColor : AppTheme.accentColor;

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
                        'Warung yang Diulas',
                        style: textTheme.labelMedium?.copyWith(
                          color:
                              AppTheme.textPrimaryColor.withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        provider.warungName.isNotEmpty
                            ? provider.warungName
                            : _resolvedWarungName,
                        style: textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                border: Border.all(
                  color: badgeColor.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    isEdit
                        ? Icons.edit_note_rounded
                        : Icons.rate_review_outlined,
                    color: badgeColor,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          isEdit
                              ? 'Mode Perbarui Ulasan'
                              : 'Belum Ada Ulasan Darimu',
                          style: textTheme.titleSmall?.copyWith(
                            color: badgeColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEdit
                              ? 'Kamu sudah pernah mengulas warung ini. Perubahan akan memperbarui ulasanmu sebelumnya (aturan 1 ulasan per warung).'
                              : 'Bagikan pengalaman rasa (1–10) dan ukuran porsi secara jujur untuk membantu anak kos lainnya.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppTheme.textPrimaryColor
                                .withValues(alpha: 0.85),
                          ),
                        ),
                      ],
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

  Widget _buildScoreSelectorCard(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    final selectedScore = provider.selectedScore;
    final tasteLabel = provider.currentTasteLabel;
    final scoreError =
        _showSelectionValidation ? provider.validateScore() : null;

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
                const Icon(
                  Icons.star_rate_rounded,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Skor Rasa Anak Kos (1–10)',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Label rasa dikunci otomatis oleh sistem berdasarkan skor yang kamu pilih.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            _buildTastePreviewBanner(
              selectedScore: selectedScore,
              tasteLabel: tasteLabel,
              textTheme: textTheme,
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: AppConstants.maxRatingScore,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final scoreValue = index + 1;
                final isSelected = selectedScore == scoreValue;
                final scoreColor = _tasteColorForScore(scoreValue);

                return InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  onTap: provider.isSubmitting
                      ? null
                      : () => provider.selectScore(scoreValue),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? scoreColor
                          : AppTheme.backgroundColor,
                      borderRadius:
                          BorderRadius.circular(AppTheme.defaultRadius),
                      border: Border.all(
                        color: isSelected
                            ? scoreColor
                            : AppTheme.textPrimaryColor
                                .withValues(alpha: 0.16),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      '$scoreValue',
                      style: textTheme.titleMedium?.copyWith(
                        color: isSelected
                            ? AppTheme.cardColor
                            : AppTheme.textPrimaryColor,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _buildScaleChip('9–10 Enak', AppTheme.accentColor, textTheme),
                _buildScaleChip(
                    '6–8 Lumayan', AppTheme.primaryColor, textTheme),
                _buildScaleChip(
                    '3–5 Kurang Enak', AppTheme.secondaryColor, textTheme),
                _buildScaleChip(
                    '1–2 Busuk', AppTheme.secondaryColor, textTheme),
              ],
            ),
            if (scoreError != null) ...<Widget>[
              const SizedBox(height: 10),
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
                      scoreError,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.secondaryColor,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildTastePreviewBanner({
    required int? selectedScore,
    required String? tasteLabel,
    required TextTheme textTheme,
  }) {
    if (selectedScore == null || tasteLabel == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          border: Border.all(
            color: AppTheme.textPrimaryColor.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.star_outline_rounded,
              color: AppTheme.textPrimaryColor.withValues(alpha: 0.65),
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Belum ada skor dipilih — ketuk angka 1 sampai 10 di bawah untuk melihat label rasa otomatis.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final color = _tasteColorForScore(selectedScore);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            _tasteIconForScore(selectedScore),
            color: color,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Skor $selectedScore / 10',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                  ),
                ),
                Text(
                  tasteLabel,
                  style: textTheme.titleLarge?.copyWith(color: color),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            ),
            child: Text(
              tasteLabel,
              style: textTheme.labelMedium?.copyWith(
                color: AppTheme.cardColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScaleChip(String label, Color color, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPortionSelectorCard(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    final portionError =
        _showSelectionValidation ? provider.validatePortionSize() : null;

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
                const Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ukuran Porsi',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Pilih ukuran porsi nyata yang kamu dapatkan saat makan di warung ini.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            ...AppConstants.portionSizes.map((portion) {
              final isSelected = provider.selectedPortionSize == portion;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                  onTap: provider.isSubmitting
                      ? null
                      : () => provider.selectPortionSize(portion),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryColor.withValues(alpha: 0.14)
                          : AppTheme.backgroundColor,
                      borderRadius:
                          BorderRadius.circular(AppTheme.defaultRadius),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.textPrimaryColor
                                .withValues(alpha: 0.15),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          _portionIcon(portion),
                          color: isSelected
                              ? AppTheme.primaryColor
                              : AppTheme.textPrimaryColor,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                portion,
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppTheme.textPrimaryColor,
                                ),
                              ),
                              Text(
                                _portionSubtitle(portion),
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textPrimaryColor
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected
                              ? AppTheme.primaryColor
                              : AppTheme.textPrimaryColor
                                  .withValues(alpha: 0.4),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (portionError != null) ...<Widget>[
              const SizedBox(height: 2),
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
                      portionError,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.secondaryColor,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildCommentCard(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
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
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Komentar Jujur Anak Kos',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Ceritakan rasa lauk, sambal, kebersihan, atau kecocokan harganya.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _commentController,
              enabled: !provider.isSubmitting,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Contoh: Nasi banyak, ayam gorengnya gurih, sambal pedas mantap buat harga Rp10.000!',
                alignLabelWithHint: true,
              ),
              validator: provider.validateComment,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitErrorBanner(String errorMessage, TextTheme textTheme) {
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
                    'Ulasan Belum Tersimpan',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    errorMessage,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _handleSubmit,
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

  Widget _buildSubmitButton(
    ReviewCuratorProvider provider,
    TextTheme textTheme,
  ) {
    final isEdit = provider.isEditMode;
    final buttonLabel = provider.isSubmitting
        ? (isEdit ? 'Memperbarui Ulasan...' : 'Mengirim Ulasan...')
        : (isEdit ? 'Perbarui Ulasan' : 'Kirim Ulasan');

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: provider.isSubmitting ? null : _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: AppTheme.cardColor,
          disabledBackgroundColor:
              AppTheme.primaryColor.withValues(alpha: 0.55),
          disabledForegroundColor: AppTheme.cardColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
        ),
        icon: provider.isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppTheme.cardColor,
                ),
              )
            : Icon(isEdit ? Icons.edit_rounded : Icons.send_rounded),
        label: Text(
          buttonLabel,
          style: textTheme.labelLarge?.copyWith(color: AppTheme.cardColor),
        ),
      ),
    );
  }
}
