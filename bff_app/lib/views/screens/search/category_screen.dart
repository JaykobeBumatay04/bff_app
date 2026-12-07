import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/search_controller.dart';
import 'package:bff_app/services/search_service.dart';
import 'package:bff_app/views/screens/search/search_widgets.dart';

/// RJ-07 Category results (opened from Home when location is off).
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _controller = BffSearchController();

  /// UI only: true while the first catalog refresh runs, so an empty list
  /// shows skeletons instead of "No meals found".
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    if (SearchService.isConfigured || SearchService.isSupabaseReady) {
      _refreshing = true;
      unawaited(_refreshCatalog());
    }
  }

  Future<void> _refreshCatalog() async {
    try {
      await _controller.refreshCatalog(force: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _readCategory(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && arg.trim().isNotEmpty) return arg.trim();
    return 'Rice meals';
  }

  @override
  Widget build(BuildContext context) {
    final category = _readCategory(context);
    final meals = _controller.mealsByCategory(category);
    final loading = _refreshing && meals.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(title: category),
      body: BffFadeSwitcher(
        stateKey: loading
            ? 'loading'
            : meals.isEmpty
                ? 'empty'
                : 'list',
        child: loading
          ? ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.lg,
                AppSpacing.screenPadding,
                AppSpacing.xl,
              ),
              children: const [
                SkeletonLine(width: 140, height: 12),
                SizedBox(height: AppSpacing.md),
                SkeletonList(item: SkeletonPlaceCard(), count: 5),
              ],
            )
          : meals.isEmpty
          ? SingleChildScrollView(
              child: RjEmptyState(
                icon: Icons.restaurant_menu,
                title: 'No meals found',
                message: 'There are no meals listed under $category yet.',
                buttonLabel: 'Back to Home',
                onButton: () => Navigator.pop(context),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.lg,
                AppSpacing.screenPadding,
                AppSpacing.xl,
              ),
              children: [
                Text(
                  '${meals.length} ${meals.length == 1 ? 'meal' : 'meals'} in $category',
                  style: rjMetaStyle,
                ),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < meals.length; i++) ...[
                  RjMealCard(
                    mealName: meals[i].name,
                    placeName: meals[i].placeName,
                    price: meals[i].price,
                    rating: meals[i].rating,
                    distance: meals[i].distanceLabel.isEmpty ? null : meals[i].distanceLabel,
                    imageUrl: meals[i].imageUrl,
                    category: meals[i].category,
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.establishment,
                      arguments: meals[i].placeId,
                    ),
                  ),
                  if (i < meals.length - 1) const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
      ),
    );
  }
}