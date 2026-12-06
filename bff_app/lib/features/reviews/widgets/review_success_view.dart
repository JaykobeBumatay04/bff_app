import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// CO-06: Confirmation view
class ReviewSuccessView extends StatelessWidget {
  const ReviewSuccessView({
    super.key,
    required this.placeName,
    required this.onDone,
  });

  final String placeName;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Review posted!', style: AppText.h1),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Thanks for sharing your review for $placeName.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            BffButton(
              label: 'Back to reviews',
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}