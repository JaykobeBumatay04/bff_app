import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/review_controller.dart';
import '../widgets/review_success_view.dart';

/// CO-03 to CO-06
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  static const _samplePhotoUrl =
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=600';

  final _controller = ReviewController();
  final _commentController = TextEditingController();

  int _rating = 0;
  String? _photoUrl;
  bool _submitted = false;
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

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap a star to rate';
    }
  }

  void _togglePhoto() {
    setState(() {
      _photoUrl = _photoUrl == null ? _samplePhotoUrl : null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final ok = await _controller.submitReview(
      rating: _rating,
      comment: _commentController.text,
      photoUrl: _photoUrl,
    );

    if (ok && mounted) {
      showBffToast(
        context,
        'Review submitted',
        icon: Icons.check_circle_outline,
      );
      setState(() => _submitted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(title: 'Write a review'),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_submitted) {
            return ReviewSuccessView(
              placeName: _controller.placeName,
              onDone: () => Navigator.pop(context, true),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_controller.placeName, style: AppText.h2),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Share how the food, price, and service were.',
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                BffCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your rating', style: AppText.bodyMedium),
                      const SizedBox(height: AppSpacing.sm),
                      StarRating(
                        rating: _rating.toDouble(),
                        size: 34,
                        spacing: 6,
                        onChanged: (value) {
                          _controller.clearError();
                          setState(() => _rating = value);
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _ratingLabel(_rating),
                        style: AppText.caption.copyWith(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Your review', style: AppText.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _commentController,
                  minLines: 4,
                  maxLines: 6,
                  onChanged: (_) => _controller.clearError(),
                  decoration: InputDecoration(
                    hintText: 'Write what you liked or what could be better...',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Text('Add a photo (optional)', style: AppText.bodyMedium),
                    const Spacer(),
                    if (_photoUrl != null)
                      TextButton(
                        onPressed: _togglePhoto,
                        child: Text(
                          'Remove',
                          style: AppText.caption.copyWith(color: AppColors.error),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                GestureDetector(
                  onTap: _togglePhoto,
                  child: PhotoBox(
                    width: double.infinity,
                    height: 150,
                    imageUrl: _photoUrl,
                    label: 'Tap to add photo',
                    radius: AppSpacing.radiusMd,
                  ),
                ),
                if (_controller.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _controller.errorMessage!,
                    style: AppText.caption.copyWith(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                BffButton(
                  label: _controller.isSubmitting ? 'Submitting...' : 'Submit review',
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