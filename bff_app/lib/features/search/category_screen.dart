import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/supabase_client.dart';
import 'search_controller.dart';
import 'search_service.dart';

/// RJ-07 Category results (opened from Home when location is off).
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _controller = BffSearchController();

  @override
  void initState() {
    super.initState();
    if (SearchService.isConfigured || isSupabaseInitialized) {
      unawaited(_refreshCatalog());
    }
  }

  Future<void> _refreshCatalog() async {
    await _controller.refreshCatalog(force: true);
    if (mounted) setState(() {});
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

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(title: category),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.md,
            ),
            child: Text(
              '${meals.length} ${meals.length == 1 ? 'meal' : 'meals'} in $category',
              style: AppText.caption.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(
            child: meals.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.restaurant_menu,
                        title: 'No meals found',
                        message: 'There are no meals listed under $category yet.',
                        buttonLabel: 'Back to Home',
                        onButton: () => Navigator.pop(context),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    itemCount: meals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final meal = meals[index];
                      return MealCard(
                        mealName: meal.name,
                        placeName: meal.placeName,
                        price: meal.price,
                        rating: meal.rating,
                        distance: meal.distanceLabel.isEmpty ? null : meal.distanceLabel,
                        imageUrl: meal.imageUrl,
                        onTap: () => Navigator.pushNamed(
                          context,
                          Routes.establishment,
                          arguments: meal.placeId,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}