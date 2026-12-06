import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../../data/supabase_client.dart';
import 'search_controller.dart';
import 'search_models.dart';
import 'search_service.dart';

enum _SavedTab { meals, places }

/// RJ-11 Saved items (Meals & Places tabs) & RJ-12 No saved items yet.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _controller = BffSearchController();
  _SavedTab _tab = _SavedTab.meals;
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    if (SearchService.isConfigured || isSupabaseInitialized) {
      _isInitialLoading = true;
      unawaited(_loadData());
    }
  }

  Future<void> _loadData() async {
    try {
      await Future.wait([
        _controller.refreshCatalog(),
        _controller.loadSavedItems(force: true),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onNavTap(BffTab tab) {
    final route = switch (tab) {
      BffTab.home => Routes.home,
      BffTab.map => Routes.map,
      BffTab.saved => null,
      BffTab.account => Routes.account,
    };
    if (route != null) Navigator.pushReplacementNamed(context, route);
  }

  Future<void> _removeMeal(Meal meal) async {
    try {
      await _controller.toggleSavedMeal(meal.id);
      if (!mounted) return;
      showBffToast(
        context,
        'Removed ${meal.name} from saved',
        icon: Icons.delete_outline,
      );
    } catch (_) {
      if (!mounted) return;
      showBffToast(
        context,
        'Could not remove saved meal. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _removePlace(EstablishmentDetail place) async {
    try {
      await _controller.toggleSavedPlace(place.id);
      if (!mounted) return;
      showBffToast(
        context,
        'Removed ${place.name} from saved',
        icon: Icons.delete_outline,
      );
    } catch (_) {
      if (!mounted) return;
      showBffToast(
        context,
        'Could not remove saved place. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: const BffAppBar(title: 'Saved', showBack: false),
      bottomNavigationBar: BffBottomNav(current: BffTab.saved, onTap: _onNavTap),
      body: ListenableBuilder(
        listenable: BffSearchController.savedListenable,
        builder: (context, _) {
          final savedMeals = _controller.getSavedMeals();
          final savedPlaces = _controller.getSavedPlaces();
          final nothingSaved = savedMeals.isEmpty && savedPlaces.isEmpty;

          if ((_isInitialLoading || _controller.isLoadingSaved) && nothingSaved) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (nothingSaved) {
            return Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.bookmark_border,
                  title: 'No saved items yet',
                  message: 'Tap Save on a meal or place to keep it here.',
                  buttonLabel: 'Find meals',
                  onButton: () => Navigator.pushNamed(context, Routes.search),
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                  vertical: AppSpacing.md,
                ),
                child: BffChipGroup(
                  children: [
                    BffChip(
                      label: 'Meals (${savedMeals.length})',
                      selected: _tab == _SavedTab.meals,
                      onTap: () => setState(() => _tab = _SavedTab.meals),
                    ),
                    BffChip(
                      label: 'Places (${savedPlaces.length})',
                      selected: _tab == _SavedTab.places,
                      onTap: () => setState(() => _tab = _SavedTab.places),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              Expanded(
                child: _tab == _SavedTab.meals
                    ? _buildMealsList(savedMeals)
                    : _buildPlacesList(savedPlaces),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMealsList(List<Meal> meals) {
    if (meals.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.restaurant_outlined,
            title: 'No saved meals',
            message: 'Bookmark meals from any establishment menu to see them here.',
            buttonLabel: 'Find meals',
            onButton: () => Navigator.pushNamed(context, Routes.search),
          ),
        ),
      );
    }

    return ListView.separated(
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
            arguments: meal,
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.textMuted),
            tooltip: 'Remove saved meal',
            onPressed: () => _removeMeal(meal),
          ),
        );
      },
    );
  }

  Widget _buildPlacesList(List<EstablishmentDetail> places) {
    if (places.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No saved places',
            message: 'Tap Save place on an establishment page to keep it here.',
            buttonLabel: 'Explore nearby',
            onButton: () => Navigator.pushReplacementNamed(context, Routes.home),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      itemCount: places.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final place = places[index];
        return PlaceCard(
          name: place.name,
          type: place.type,
          distance: place.distanceLabel.isEmpty ? null : place.distanceLabel,
          rating: place.rating,
          priceRange: place.priceRange.isEmpty ? null : place.priceRange,
          imageUrl: place.imageUrl,
          onTap: () => Navigator.pushNamed(
            context,
            Routes.establishment,
            arguments: place,
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.textMuted),
            tooltip: 'Remove saved place',
            onPressed: () => _removePlace(place),
          ),
        );
      },
    );
  }
}