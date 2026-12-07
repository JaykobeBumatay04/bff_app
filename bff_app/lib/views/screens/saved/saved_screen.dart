import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/search_controller.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/services/search_service.dart';
import 'package:bff_app/views/screens/search/search_widgets.dart';

enum _SavedTab { meals, places }

const _listPadding = EdgeInsets.fromLTRB(
  AppSpacing.screenPadding,
  AppSpacing.md,
  AppSpacing.screenPadding,
  AppSpacing.xl,
);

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
    if (SearchService.isConfigured || SearchService.isSupabaseReady) {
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
          final loading = (_isInitialLoading || _controller.isLoadingSaved) && nothingSaved;

          final Widget content;
          if (loading) {
            content = ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: _listPadding,
              children: const [SkeletonList(item: SkeletonPlaceCard(), count: 4)],
            );
          } else if (nothingSaved) {
            content = SingleChildScrollView(
              child: RjEmptyState(
                icon: Icons.bookmark_border,
                title: 'No saved items yet',
                message: 'Tap Save on a meal or place to keep it here.',
                buttonLabel: 'Find meals',
                onButton: () => Navigator.pushNamed(context, Routes.search),
              ),
            );
          } else {
            content = _tab == _SavedTab.meals
                ? _buildMealsList(savedMeals)
                : _buildPlacesList(savedPlaces);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.lg,
                  AppSpacing.screenPadding,
                  0,
                ),
                child: BffChipGroup(
                  children: [
                    RjChip(
                      label: 'Meals',
                      selected: _tab == _SavedTab.meals,
                      onTap: () => setState(() => _tab = _SavedTab.meals),
                    ),
                    RjChip(
                      label: 'Places',
                      selected: _tab == _SavedTab.places,
                      onTap: () => setState(() => _tab = _SavedTab.places),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BffFadeSwitcher(
                  stateKey: loading
                      ? 'loading'
                      : nothingSaved
                          ? 'empty'
                          : _tab,
                  child: content,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMealsList(List<Meal> meals) {
    if (meals.isEmpty) {
      return SingleChildScrollView(
        child: RjEmptyState(
          icon: Icons.restaurant_outlined,
          title: 'No saved meals',
          message: 'Bookmark meals from any establishment menu to see them here.',
          buttonLabel: 'Find meals',
          onButton: () => Navigator.pushNamed(context, Routes.search),
        ),
      );
    }

    return ListView.separated(
      padding: _listPadding,
      itemCount: meals.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final meal = meals[index];
        return RjMealCard(
          mealName: meal.name,
          placeName: meal.placeName,
          price: meal.price,
          rating: meal.rating,
          distance: meal.distanceLabel.isEmpty ? null : meal.distanceLabel,
          imageUrl: meal.imageUrl,
          category: meal.category,
          onTap: () => Navigator.pushNamed(
            context,
            Routes.establishment,
            arguments: meal,
          ),
          trailing: RjTrashButton(
            tooltip: 'Remove saved meal',
            onPressed: () => _removeMeal(meal),
          ),
        );
      },
    );
  }

  Widget _buildPlacesList(List<EstablishmentDetail> places) {
    if (places.isEmpty) {
      return SingleChildScrollView(
        child: RjEmptyState(
          icon: Icons.storefront_outlined,
          title: 'No saved places',
          message: 'Tap Save place on an establishment page to keep it here.',
          buttonLabel: 'Explore nearby',
          onButton: () => Navigator.pushReplacementNamed(context, Routes.home),
        ),
      );
    }

    return ListView.separated(
      padding: _listPadding,
      itemCount: places.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final place = places[index];
        return RjPlaceCard(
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
          trailing: RjTrashButton(
            tooltip: 'Remove saved place',
            onPressed: () => _removePlace(place),
          ),
        );
      },
    );
  }
}