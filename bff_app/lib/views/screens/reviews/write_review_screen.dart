import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/review_controller.dart';
import 'package:bff_app/views/screens/reviews/widgets/rating_summary_card.dart';

/// CO-03 to CO-06
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _controller = ReviewController();
  final _commentController = TextEditingController();
  final _picker = ImagePicker();

  int _rating = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final arg = ModalRoute.of(context)?.settings.arguments;
    _controller.loadFromRouteArgument(arg);
  }

  @override
  void dispose() {
    _commentController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1080,
      imageQuality: 70,
    );
    if (picked == null || !mounted) return;
    await _controller.setSelectedPhoto(picked);
  }

  void _showPhotoOptions() {
    showBffSheet(
      context,
      title: 'Add a photo',
      child: BffGroup(
        children: [
          BffListRow(
            icon: Icons.camera_alt_outlined,
            title: 'Take a photo',
            subtitle: 'Use your camera',
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.camera);
            },
          ),
          BffListRow(
            icon: Icons.photo_library_outlined,
            title: 'Choose from gallery',
            subtitle: 'Pick an existing photo',
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.gallery);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final ok = await _controller.submitReview(
      rating: _rating,
      comment: _commentController.text,
    );

    // CO-07: back to the list, which shows the "Review posted" toast.
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: BffAppBar(title: 'Write a review'),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final ratingError = _controller.ratingError;
          final commentError = _controller.commentError;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReviewsPlaceName(_controller.placeName),
                const SizedBox(height: AppSpacing.md),
                Text('Your rating', style: _sectionLabel),
                const SizedBox(height: AppSpacing.md),
                StarRating(
                  rating: _rating.toDouble(),
                  size: 34,
                  spacing: 10,
                  onChanged: (value) {
                    _controller.clearRatingError();
                    setState(() => _rating = value);
                  },
                ),
                if (ratingError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  BffErrorText(ratingError),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Your review', style: AppText.body),
                const SizedBox(height: AppSpacing.sm),
                _ReviewField(
                  controller: _commentController,
                  hasError: commentError != null,
                  onChanged: (_) => _controller.clearCommentError(),
                ),
                if (commentError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  BffErrorText(commentError),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Photo (optional)', style: _sectionLabel),
                const SizedBox(height: AppSpacing.md),
                if (_controller.hasSelectedPhoto)
                  _SelectedPhotoTile(
                    bytes: _controller.selectedPhotoBytes!,
                    onChange: _showPhotoOptions,
                    onRemove: _controller.clearSelectedPhoto,
                  )
                else
                  _AddPhotoTile(onTap: _showPhotoOptions),
                if (_controller.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  BffErrorText(_controller.errorMessage!),
                ],
                const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
                BffButton(
                  label: _controller.isSubmitting ? 'Posting...' : 'Post review',
                  onPressed: _controller.isSubmitting ? null : _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bold section label ("Your rating", "Photo (optional)") from the mockups.
TextStyle get _sectionLabel => AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w600);

const double _photoAreaHeight = 200;

/// Multi-line review field with a red border when invalid (CO-06).
class _ReviewField extends StatelessWidget {
  const _ReviewField({
    required this.controller,
    required this.hasError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool hasError;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      borderSide: const BorderSide(color: AppColors.error, width: 1.5),
    );

    return TextField(
      controller: controller,
      minLines: 3,
      maxLines: 6,
      onChanged: onChanged,
      style: AppText.body.copyWith(fontSize: 15),
      decoration: InputDecoration(
        hintText: 'Share what you ate and how it was',
        hintStyle: AppText.body.copyWith(fontSize: 15, color: AppColors.textMuted),
        enabledBorder: hasError ? errorBorder : null,
        focusedBorder: hasError ? errorBorder : null,
      ),
    );
  }
}

/// Empty photo area: full-width dashed orange tile.
class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add a photo',
      child: GestureDetector(
        onTap: onTap,
        child: CustomPaint(
          painter: const _DashedBorderPainter(
            color: AppColors.primary,
            fill: AppColors.primaryLight,
            radius: AppSpacing.radiusMd,
          ),
          child: SizedBox(
            width: double.infinity,
            height: _photoAreaHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_camera_outlined, size: 26, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Add a photo',
                  style: AppText.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text('Take a photo or choose from gallery', style: AppText.caption),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected photo: fills the same area. ✕ removes it; the "Change photo"
/// pill or a tap on the photo opens the picker sheet again.
class _SelectedPhotoTile extends StatelessWidget {
  const _SelectedPhotoTile({
    required this.bytes,
    required this.onChange,
    required this.onRemove,
  });

  final Uint8List bytes;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  static const Color _overlay = Color(0xB3212529); // textPrimary at 70%

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: SizedBox(
        width: double.infinity,
        height: _photoAreaHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: 'Change photo',
              child: GestureDetector(
                onTap: onChange,
                child: Image.memory(bytes, fit: BoxFit.cover),
              ),
            ),
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: Semantics(
                button: true,
                label: 'Remove photo',
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: _overlay, shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded, size: 18, color: AppColors.surface),
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: Semantics(
                button: true,
                label: 'Change photo',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onChange,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
                    decoration: BoxDecoration(
                      color: _overlay,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.refresh_rounded, size: 16, color: AppColors.surface),
                        const SizedBox(width: 6),
                        Text(
                          'Change photo',
                          style: AppText.caption.copyWith(color: AppColors.surface, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.fill, required this.radius});

  final Color color;
  final Color fill;
  final double radius;

  static const double _dash = 6;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = fill);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.fill != fill || oldDelegate.radius != radius;
}
