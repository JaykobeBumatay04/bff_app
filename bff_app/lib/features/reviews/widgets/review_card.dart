import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../models/review.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final Review review;

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.month}/${date.day}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return BffCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(review.authorName, style: AppText.bodyMedium),
              ),
              Text(
                _timeAgo(review.createdAt),
                style: AppText.caption.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          StarRating(rating: review.rating.toDouble(), size: 15),
          const SizedBox(height: AppSpacing.sm),
          Text(review.comment, style: AppText.body),
          if (review.hasPhoto) ...[
            const SizedBox(height: AppSpacing.md),
            PhotoBox(
              width: double.infinity,
              height: 150,
              imageUrl: review.photoUrl,
              radius: AppSpacing.radiusSm,
            ),
          ],
        ],
      ),
    );
  }
}