import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// CO-07
class ReviewsEmptyView extends StatelessWidget {
  const ReviewsEmptyView({
    super.key,
    required this.placeName,
    required this.onWriteReview,
  });

  final String placeName;
  final VoidCallback onWriteReview;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.rate_review_outlined,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('No reviews yet', style: AppText.h2),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Be the first to rate and review $placeName.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            BffButton(
              label: 'Write a review',
              icon: Icons.edit_outlined,
              expand: false,
              onPressed: onWriteReview,
            ),
          ],
        ),
      ),
    );
  }
}