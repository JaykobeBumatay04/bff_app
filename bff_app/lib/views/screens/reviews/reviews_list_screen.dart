import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/review_controller.dart';
import 'package:bff_app/views/screens/reviews/widgets/rating_summary_card.dart';
import 'package:bff_app/views/screens/reviews/widgets/review_card.dart';
import 'package:bff_app/views/screens/reviews/widgets/reviews_empty_view.dart';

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
      showBffToast(context, 'Review posted', icon: Icons.check_circle_outline);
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
          final state = _controller.isLoading
              ? 'loading'
              : _controller.errorMessage != null
                  ? 'error'
                  : _controller.isEmptyReviews
                      ? 'empty'
                      : 'list';
          return BffFadeSwitcher(stateKey: state, child: _body());
        },
      ),
    );
  }

  Widget _body() {
    if (_controller.isLoading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: const [
          Shimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(width: 160, height: 12),
                SizedBox(height: AppSpacing.md),
                SkeletonBox(height: 134, radius: AppSpacing.radiusMd),
                SizedBox(height: AppSpacing.md),
                SkeletonBox(height: 46, radius: AppSpacing.radiusMd),
                SizedBox(height: AppSpacing.xs),
                SkeletonReviewItem(),
                SkeletonReviewItem(),
                SkeletonReviewItem(),
              ],
            ),
          ),
        ],
      );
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.screenPadding,
        AppSpacing.screenPadding,
        AppSpacing.xl,
      ),
      children: [
        ReviewsPlaceName(_controller.placeName),
        const SizedBox(height: AppSpacing.md),
        RatingSummaryCard(reviews: _controller.reviews),
        const SizedBox(height: AppSpacing.md),
        BffButton(
          label: 'Write a review',
          icon: Icons.edit_outlined,
          onPressed: _openWriteReview,
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final review in _controller.reviews) ReviewCard(review: review),
      ],
    );
  }
}
