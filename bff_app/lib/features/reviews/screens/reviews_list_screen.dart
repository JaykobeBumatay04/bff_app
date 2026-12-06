import 'package:flutter/material.dart';

import '../../../core/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/review_controller.dart';
import '../widgets/review_card.dart';
import '../widgets/reviews_empty_view.dart';

/// CO-01, CO-02, CO-07
class ReviewsListScreen extends StatefulWidget {
  const ReviewsListScreen({super.key});

  @override
  State<ReviewsListScreen> createState() => _ReviewsListScreenState();
}

class _ReviewsListScreenState extends State<ReviewsListScreen> {
  final _controller = ReviewController();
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
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openWriteReview() async {
    final submitted = await Navigator.pushNamed(
      context,
      Routes.writeReview,
      arguments: _controller.placeId,
    );

    if (submitted == true && mounted) {
      await _controller.loadReviews(
        _controller.placeId,
        fallbackName: _controller.placeName,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(title: 'Ratings & reviews'),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_controller.errorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_controller.errorMessage!, style: AppText.body),
                    const SizedBox(height: AppSpacing.md),
                    BffButton(
                      label: 'Try again',
                      expand: false,
                      onPressed: () => _controller.loadReviews(
                        _controller.placeId,
                        fallbackName: _controller.placeName,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (_controller.isEmptyReviews) {
            return ReviewsEmptyView(
              placeName: _controller.placeName,
              onWriteReview: _openWriteReview,
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  children: [
                    _RatingSummaryCard(
                      placeName: _controller.placeName,
                      averageRating: _controller.averageRating,
                      reviewCount: _controller.reviewCount,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Customer reviews', style: AppText.h2),
                    const SizedBox(height: AppSpacing.md),
                    for (final review in _controller.reviews) ...[
                      ReviewCard(review: review),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.sm,
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                  ),
                  child: BffButton(
                    label: 'Write a review',
                    icon: Icons.edit_outlined,
                    onPressed: _openWriteReview,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RatingSummaryCard extends StatelessWidget {
  const _RatingSummaryCard({
    required this.placeName,
    required this.averageRating,
    required this.reviewCount,
  });

  final String placeName;
  final double averageRating;
  final int reviewCount;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Text(
            averageRating.toStringAsFixed(1),
            style: AppText.h1.copyWith(fontSize: 32),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  placeName,
                  style: AppText.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                StarRating(rating: averageRating, size: 18),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$reviewCount ${reviewCount == 1 ? 'review' : 'reviews'}',
                  style: AppText.caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}