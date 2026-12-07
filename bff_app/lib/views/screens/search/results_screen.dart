import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/core/utils/sample_meals.dart';
import 'package:bff_app/controllers/search_controller.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/services/search_service.dart';
import 'package:bff_app/views/screens/search/search_widgets.dart';

/// RJ-05 Search results, RJ-06 Smart filters (bottom sheet), RJ-08 No meals found.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _controller = BffSearchController();
  SearchFilters _filters = SearchFilters.empty;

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

  SearchQuery _readQuery(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is SearchQuery) return arg;
    return const SearchQuery();
  }

  /// RJ-05: "8 meals found · nearest first" (places counted too when shown).
  String _countLine(int places, int meals) {
    final parts = <String>[
      if (places > 0) '$places ${places == 1 ? 'place' : 'places'}',
      '$meals ${meals == 1 ? 'meal' : 'meals'}',
    ];
    return '${parts.join(' · ')} found · nearest first';
  }

  Future<void> _openFilters(SearchQuery query) async {
    final maxCeiling = _controller.priceCeiling(query.budget);
    final updated = await _showFiltersSheet<SearchFilters>(
      context,
      child: _SmartFiltersSheet(
        initial: _filters,
        maxCeiling: maxCeiling,
        budget: query.budget,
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
    final hasNoResults = places.isEmpty && meals.isEmpty;
    final loading = _refreshing && hasNoResults;

    final queryChips = <Widget>[
      if (query.craving.isNotEmpty) RjChip(label: query.craving, selected: true),
      if (query.budget != null) RjChip(label: 'Up to ₱${formatPrice(query.budget!)}', selected: true),
    ];

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: const BffAppBar(title: 'Results'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.lg,
              AppSpacing.screenPadding,
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: BffChipGroup(children: queryChips),
                ),
                // RJ-08 shows no Filters button when nothing is found.
                if (!hasNoResults) ...[
                  const SizedBox(width: AppSpacing.sm),
                  RjChip(
                    label: 'Filters',
                    icon: Icons.filter_list,
                    dark: !_filters.hasActiveFilters,
                    selected: _filters.hasActiveFilters,
                    onTap: () => _openFilters(query),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: BffFadeSwitcher(
              stateKey: loading
                  ? 'loading'
                  : hasNoResults
                      ? 'empty'
                      : 'list',
              child: loading
                ? ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.md,
                      AppSpacing.screenPadding,
                      AppSpacing.xl,
                    ),
                    children: const [
                      SkeletonLine(width: 180, height: 12),
                      SizedBox(height: AppSpacing.md),
                      SkeletonList(item: SkeletonPlaceCard(), count: 5),
                    ],
                  )
                : hasNoResults
                ? SingleChildScrollView(
                    child: RjEmptyState(
                      icon: Icons.search,
                      title: 'No meals found',
                      message: 'Try changing your craving, budget or filters.',
                      buttonLabel: _filters.hasActiveFilters ? 'Clear filters' : 'Change search',
                      onButton: () {
                        if (_filters.hasActiveFilters) {
                          setState(() => _filters = SearchFilters.empty);
                        } else {
                          Navigator.pop(context);
                        }
                      },
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.md,
                      AppSpacing.screenPadding,
                      AppSpacing.xl,
                    ),
                    children: [
                      Text(_countLine(places.length, meals.length), style: rjMetaStyle),
                      const SizedBox(height: AppSpacing.md),
                      if (places.isNotEmpty) ...[
                        _SectionLabel('Places (${places.length})'),
                        const SizedBox(height: AppSpacing.sm),
                        for (final place in places) ...[
                          RjPlaceCard(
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
                          const SizedBox(height: AppSpacing.xs),
                          _SectionLabel('Meals (${meals.length})'),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                      for (int i = 0; i < meals.length; i++) ...[
                        RjMealCard(
                          mealName: meals[i].name,
                          placeName: meals[i].placeName,
                          price: meals[i].price,
                          rating: meals[i].rating,
                          distance: meals[i].distanceLabel.isEmpty
                              ? null
                              : meals[i].distanceLabel,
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
          ),
        ],
      ),
    );
  }
}

/// "Places (2)" / "Meals (6)" labels above each group of results.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w700));
  }
}

/// RJ-06 sheet frame: handle and a bold title, no close button.
Future<T?> _showFiltersSheet<T>(BuildContext context, {required Widget child}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusSheet)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            AppSpacing.lg + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Smart filters', style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.lg),
              Flexible(child: SingleChildScrollView(child: child)),
            ],
          ),
        ),
      );
    },
  );
}

TextStyle get _sheetLabel => AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w700);

class _SmartFiltersSheet extends StatefulWidget {
  const _SmartFiltersSheet({
    required this.initial,
    required this.maxCeiling,
    this.budget,
  });

  final SearchFilters initial;
  final double maxCeiling;
  final double? budget;

  @override
  State<_SmartFiltersSheet> createState() => _SmartFiltersSheetState();
}

class _SmartFiltersSheetState extends State<_SmartFiltersSheet> {
  late Set<String> _categories;
  late Set<String> _types;
  late RangeValues _priceRange;

  /// False while there's no budget and the user hasn't picked a price range:
  /// the sheet then says "No budget entered" and applies no price filter.
  late bool _priceSet;

  bool get _noBudget => widget.budget == null;
  bool get _showRange => !_noBudget || _priceSet;

  @override
  void initState() {
    super.initState();
    _categories = Set<String>.from(widget.initial.categories);
    _types = Set<String>.from(widget.initial.establishmentTypes);
    final start = widget.initial.minPrice.clamp(0.0, widget.maxCeiling);
    final end = (widget.initial.maxPrice ?? widget.maxCeiling).clamp(start, widget.maxCeiling);
    _priceRange = RangeValues(start, end);
    _priceSet = widget.initial.minPrice > 0 || widget.initial.maxPrice != null;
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
        Text('Food category', style: _sheetLabel),
        const SizedBox(height: AppSpacing.md),
        BffChipGroup(
          children: [
            for (final category in sampleCategories.where((c) => c != 'Other'))
              RjChip(
                label: category,
                selected: _categories.contains(category),
                onTap: () => _toggle(_categories, category),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Text('Price range (₱)', style: _sheetLabel),
            const Spacer(),
            if (_showRange)
              Text(
                '₱${_priceRange.start.round()} – ₱${_priceRange.end.round()}',
                style: AppText.bodyMedium.copyWith(fontSize: 15, color: AppColors.primary),
              )
            else
              Text('No budget entered', style: rjMetaStyle),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.12),
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
            rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 10, elevation: 1),
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: RangeSlider(
            values: _priceRange,
            min: 0,
            max: widget.maxCeiling > 0 ? widget.maxCeiling : 200,
            divisions: (widget.maxCeiling > 0 ? widget.maxCeiling : 200).round().clamp(1, 40),
            onChanged: (values) => setState(() {
              _priceRange = values;
              _priceSet = true;
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: _showRange
              ? Row(
                  children: [
                    Text('Min ₱${_priceRange.start.round()}', style: rjMetaStyle),
                    const Spacer(),
                    Text('Max ₱${_priceRange.end.round()}', style: rjMetaStyle),
                  ],
                )
              : Text('Move the slider to set a price range.', style: rjMetaStyle),
        ),
        if (widget.budget != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            "Max can't go over your ₱${formatPrice(widget.budget!)} budget.",
            style: rjMetaStyle,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text('Establishment type', style: _sheetLabel),
        const SizedBox(height: AppSpacing.md),
        BffChipGroup(
          children: [
            for (final type in sampleEstablishmentTypes)
              RjChip(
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
                  // No budget and slider untouched: no price filter at all.
                  final applyPrice = _showRange;
                  final maxPrice = applyPrice && _priceRange.end < widget.maxCeiling
                      ? _priceRange.end
                      : null;
                  Navigator.pop(
                    context,
                    SearchFilters(
                      categories: _categories,
                      establishmentTypes: _types,
                      minPrice: applyPrice ? _priceRange.start : 0,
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