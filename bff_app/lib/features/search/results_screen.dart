import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/sample_data.dart';
import '../../data/sample_meals.dart';
import '../../data/supabase_client.dart';
import 'search_controller.dart';
import 'search_models.dart';
import 'search_service.dart';

/// RJ-05 Search results, RJ-06 Smart filters (bottom sheet), RJ-08 No meals found.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _controller = BffSearchController();
  SearchFilters _filters = SearchFilters.empty;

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

  SearchQuery _readQuery(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is SearchQuery) return arg;
    return const SearchQuery();
  }

  String _subtitle(SearchQuery query, int count) {
    final parts = <String>[];
    if (query.craving.isNotEmpty) parts.add('"${query.craving}"');
    if (query.budget != null) parts.add('Under ₱${formatPrice(query.budget!)}');
    final prefix = parts.isEmpty ? 'All meals' : parts.join(' · ');
    return '$prefix · $count ${count == 1 ? 'result' : 'results'}';
  }

  Future<void> _openFilters(SearchQuery query) async {
    final maxCeiling = _controller.priceCeiling(query.budget);
    final updated = await showBffSheet<SearchFilters>(
      context,
      title: 'Smart filters',
      child: _SmartFiltersSheet(
        initial: _filters,
        maxCeiling: maxCeiling,
      ),
    );
    if (updated != null && mounted) {
      setState(() => _filters = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _readQuery(context);
    final places = _controller.searchEstablishments(query: query, filters: _filters);
    final meals = _controller.searchMeals(query: query, filters: _filters);
    final totalCount = places.length + meals.length;
    final hasNoResults = places.isEmpty && meals.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(
        title: 'Search results',
        actions: [
          IconButton(
            icon: Icon(
              Icons.tune,
              color: _filters.hasActiveFilters ? AppColors.primary : AppColors.textPrimary,
            ),
            tooltip: 'Smart filters',
            onPressed: () => _openFilters(query),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _subtitle(query, totalCount),
                    style: AppText.caption.copyWith(color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                BffChip(
                  label: _filters.hasActiveFilters ? 'Filters (on)' : 'Filters',
                  icon: Icons.tune,
                  selected: _filters.hasActiveFilters,
                  onTap: () => _openFilters(query),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(
            child: hasNoResults
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No meals found',
                        message: 'Try changing your craving, budget, or filters.',
                        buttonLabel: _filters.hasActiveFilters ? 'Clear filters' : 'Change search',
                        onButton: () {
                          if (_filters.hasActiveFilters) {
                            setState(() => _filters = SearchFilters.empty);
                          } else {
                            Navigator.pop(context);
                          }
                        },
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    children: [
                      if (places.isNotEmpty) ...[
                        Text(
                          'Places (${places.length})',
                          style: AppText.h2,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        for (final place in places) ...[
                          PlaceCard(
                            name: place.name,
                            type: place.type,
                            distance: place.distanceLabel.isEmpty ? null : place.distanceLabel,
                            rating: place.rating,
                            priceRange: place.priceRange.isEmpty ? null : place.priceRange,
                            imageUrl: place.imageUrl,
                            onTap: () => Navigator.pushNamed(
                              context,
                              Routes.establishment,
                              arguments: place.id,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (meals.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Meals (${meals.length})',
                            style: AppText.h2,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                      for (int i = 0; i < meals.length; i++) ...[
                        MealCard(
                          mealName: meals[i].name,
                          placeName: meals[i].placeName,
                          price: meals[i].price,
                          rating: meals[i].rating,
                          distance: meals[i].distanceLabel.isEmpty
                              ? null
                              : meals[i].distanceLabel,
                          imageUrl: meals[i].imageUrl,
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
        ],
      ),
    );
  }
}

class _SmartFiltersSheet extends StatefulWidget {
  const _SmartFiltersSheet({
    required this.initial,
    required this.maxCeiling,
  });

  final SearchFilters initial;
  final double maxCeiling;

  @override
  State<_SmartFiltersSheet> createState() => _SmartFiltersSheetState();
}

class _SmartFiltersSheetState extends State<_SmartFiltersSheet> {
  late Set<String> _categories;
  late Set<String> _types;
  late RangeValues _priceRange;

  @override
  void initState() {
    super.initState();
    _categories = Set<String>.from(widget.initial.categories);
    _types = Set<String>.from(widget.initial.establishmentTypes);
    final start = widget.initial.minPrice.clamp(0.0, widget.maxCeiling);
    final end = (widget.initial.maxPrice ?? widget.maxCeiling).clamp(start, widget.maxCeiling);
    _priceRange = RangeValues(start, end);
  }

  void _toggle(Set<String> target, String value) {
    setState(() {
      if (!target.add(value)) target.remove(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Food category', style: AppText.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        BffChipGroup(
          children: [
            for (final category in sampleCategories)
              BffChip(
                label: category,
                selected: _categories.contains(category),
                onTap: () => _toggle(_categories, category),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Text('Price range', style: AppText.bodyMedium),
            const Spacer(),
            Text(
              '₱${_priceRange.start.round()} – ₱${_priceRange.end.round()}',
              style: AppText.bodyMedium.copyWith(color: AppColors.secondary),
            ),
          ],
        ),
        RangeSlider(
          values: _priceRange,
          min: 0,
          max: widget.maxCeiling > 0 ? widget.maxCeiling : 200,
          divisions: (widget.maxCeiling > 0 ? widget.maxCeiling : 200).round().clamp(1, 40),
          activeColor: AppColors.primary,
          inactiveColor: AppColors.border,
          onChanged: (values) => setState(() => _priceRange = values),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Establishment type', style: AppText.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        BffChipGroup(
          children: [
            for (final type in sampleEstablishmentTypes)
              BffChip(
                label: type,
                selected: _types.contains(type),
                onTap: () => _toggle(_types, type),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: BffButton(
                label: 'Clear',
                kind: BffButtonKind.secondary,
                onPressed: () => Navigator.pop(context, SearchFilters.empty),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: BffButton(
                label: 'Apply',
                onPressed: () {
                  final maxPrice =
                      _priceRange.end < widget.maxCeiling ? _priceRange.end : null;
                  Navigator.pop(
                    context,
                    SearchFilters(
                      categories: _categories,
                      establishmentTypes: _types,
                      minPrice: _priceRange.start,
                      maxPrice: maxPrice,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}