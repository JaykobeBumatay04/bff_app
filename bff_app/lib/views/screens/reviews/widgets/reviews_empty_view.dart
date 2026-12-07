import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/views/screens/reviews/widgets/rating_summary_card.dart';

/// CO-02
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
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        ReviewsPlaceName(placeName),
        const SizedBox(height: AppSpacing.md),
        const RatingSummaryCard(reviews: []),
        const SizedBox(height: 44),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.star_outline_rounded,
              size: 40,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'No reviews yet',
          textAlign: TextAlign.center,
          style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Be the first to review this place.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(fontSize: 15, color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: BffButton(
            label: 'Write a review',
            expand: false,
            onPressed: onWriteReview,
          ),
        ),
      ],
    );
  }
}
