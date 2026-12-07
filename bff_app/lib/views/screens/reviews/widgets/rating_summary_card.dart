import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/models/review.dart';

/// Muted place name shown above the summary card and on the review form.
class ReviewsPlaceName extends StatelessWidget {
  const ReviewsPlaceName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.body.copyWith(color: AppColors.textMuted),
    );
  }
}

/// CO-01: big average + stars + count on the left, 5→1 bars on the right.
/// With no reviews (CO-02) it shows a dash and "No ratings yet".
class RatingSummaryCard extends StatelessWidget {
  const RatingSummaryCard({super.key, required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return BffCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StarRating(rating: 0, size: 16, spacing: 2),
                const SizedBox(height: 2),
                Text('No ratings yet', style: AppText.caption.copyWith(fontSize: 13)),
              ],
            ),
          ],
        ),
      );
    }

    final count = reviews.length;
    final average = reviews.fold<int>(0, (sum, r) => sum + r.rating) / count;
    final perStar = List<int>.filled(6, 0);
    for (final r in reviews) {
      if (r.rating >= 1 && r.rating <= 5) perStar[r.rating]++;
    }

    return BffCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 18, AppSpacing.lg, 18),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  average.toStringAsFixed(1),
                  style: AppText.h1.copyWith(fontSize: 40, height: 1.1, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                StarRating(rating: average, size: 14, spacing: 1),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$count ${count == 1 ? 'review' : 'reviews'}',
                  style: AppText.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: EdgeInsets.only(bottom: star > 1 ? 7 : 0),
                    child: _RatingBar(star: star, fraction: perStar[star] / count),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.star, required this.fraction});

  final int star;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 10,
          child: Text('$star', style: AppText.caption.copyWith(height: 1.2)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            height: 6,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            ),
            child: FractionallySizedBox(
              widthFactor: fraction.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.star,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
