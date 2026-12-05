import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/supabase_client.dart';
import 'search_controller.dart';
import 'search_models.dart';
import 'search_service.dart';

/// RJ-09 Establishment details & RJ-10 Save / unsave meals and places.
class EstablishmentScreen extends StatefulWidget {
  const EstablishmentScreen({super.key});

  @override
  State<EstablishmentScreen> createState() => _EstablishmentScreenState();
}

class _EstablishmentScreenState extends State<EstablishmentScreen> {
  final _controller = BffSearchController();
  EstablishmentDetail? _place;
  List<Meal> _menu = const [];
  bool _isLoading = false;
  bool _isLoadingMenu = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadSavedItems(force: true));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final arg = ModalRoute.of(context)?.settings.arguments;
    final resolved = _controller.resolveEstablishment(arg);
    _place = resolved;
    if (resolved != null) {
      _menu = _controller.menuForPlace(resolved.id);
    }

    final canQuerySupabase =
        SearchService.isConfigured || isSupabaseInitialized;
    if (canQuerySupabase && arg != null) {
      if (resolved == null) {
        _isLoading = true;
        unawaited(_resolveAsync(arg));
      } else {
        _isLoadingMenu = true;
        unawaited(_refreshDetailsAndMenu(arg, resolved));
      }
    }
  }

  Future<void> _resolveAsync(Object? arg) async {
    final fetched = await _controller.fetchEstablishment(arg);
    List<Meal> menu = const [];
    if (fetched != null) {
      menu = await _controller.fetchMenuForPlace(fetched);
    }
    if (!mounted) return;
    setState(() {
      _place = fetched;
      _menu = menu;
      _isLoading = false;
      _isLoadingMenu = false;
    });
  }

  Future<void> _refreshDetailsAndMenu(
    Object? arg,
    EstablishmentDetail initial,
  ) async {
    var target = initial;
    if (arg is! EstablishmentDetail) {
      final fetched = await _controller.fetchEstablishment(arg);
      if (fetched != null) {
        target = fetched;
      }
    }
    final menu = await _controller.fetchMenuForPlace(target);
    if (!mounted) return;
    setState(() {
      _place = target;
      _menu = menu;
      _isLoadingMenu = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _togglePlace(EstablishmentDetail place) async {
    try {
      final saved = await _controller.toggleSavedPlace(place.id);
      if (!mounted) return;
      showBffToast(
        context,
        saved ? 'Saved place to favorites' : 'Removed place from saved',
        icon: saved ? Icons.bookmark : Icons.bookmark_border,
      );
    } catch (_) {
      if (!mounted) return;
      showBffToast(
        context,
        'Could not update saved place. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _toggleMeal(Meal meal) async {
    try {
      final saved = await _controller.toggleSavedMeal(meal.id);
      if (!mounted) return;
      showBffToast(
        context,
        saved ? 'Saved ${meal.name} to favorites' : 'Removed ${meal.name} from saved',
        icon: saved ? Icons.bookmark : Icons.bookmark_border,
      );
    } catch (_) {
      if (!mounted) return;
      showBffToast(
        context,
        'Could not update saved meal. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _place == null) {
      return const Scaffold(
        backgroundColor: AppColors.screen,
        appBar: BffAppBar(title: 'Loading...'),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final place = _place;
    if (place == null) {
      return Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Place not found'),
        body: Center(
          child: EmptyState(
            icon: Icons.storefront_outlined,
            title: 'Place not found',
            message: 'We couldn’t find details for this establishment.',
            buttonLabel: 'Go back',
            onButton: () => Navigator.canPop(context)
                ? Navigator.pop(context)
                : Navigator.pushReplacementNamed(context, Routes.home),
          ),
        ),
      );
    }

    final menu = _menu;
    final subtitleParts = [
      if (place.type.trim().isNotEmpty) place.type.trim(),
      if (place.distanceLabel.trim().isNotEmpty) place.distanceLabel.trim(),
      if (place.priceRange.trim().isNotEmpty) place.priceRange.trim(),
    ];
    final hasRating = place.rating != null && place.reviewCount > 0;

    return ListenableBuilder(
      listenable: BffSearchController.savedListenable,
      builder: (context, _) {
        final placeSaved = _controller.isPlaceSaved(place.id);

        return Scaffold(
          backgroundColor: AppColors.screen,
          appBar: BffAppBar(
            title: place.name,
            actions: [
              IconButton(
                icon: Icon(
                  placeSaved ? Icons.bookmark : Icons.bookmark_border,
                  color: placeSaved ? AppColors.primary : AppColors.textPrimary,
                ),
                tooltip: placeSaved ? 'Unsave place' : 'Save place',
                onPressed: () => _togglePlace(place),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              PhotoBox(
                width: double.infinity,
                height: 180,
                imageUrl: place.imageUrl,
                label: place.name,
                radius: AppSpacing.radiusMd,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(place.name, style: AppText.h1),
              if (subtitleParts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitleParts.join(' · '),
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  StarRating(rating: hasRating ? place.rating! : 0, size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    !hasRating
                        ? 'No reviews yet'
                        : '${place.rating!.toStringAsFixed(1)} (${place.reviewCount} reviews)',
                    style: AppText.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: BffButton(
                      label: 'Directions',
                      icon: Icons.near_me_outlined,
                      onPressed: () => Navigator.pushNamed(
                        context,
                        Routes.directions,
                        arguments: place,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: BffButton(
                      label: placeSaved ? 'Saved' : 'Save place',
                      icon: placeSaved ? Icons.bookmark : Icons.bookmark_border,
                      kind: placeSaved ? BffButtonKind.primary : BffButtonKind.secondary,
                      onPressed: () => _togglePlace(place),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              BffGroup(
                children: [
                  BffListRow(
                    icon: Icons.location_on_outlined,
                    title: 'Address',
                    subtitle: place.address.trim().isEmpty
                        ? 'Address unavailable'
                        : place.address,
                    showChevron: false,
                  ),
                  BffListRow(
                    icon: Icons.schedule,
                    title: 'Operating hours',
                    subtitle: place.hours.trim().isEmpty
                        ? 'Hours unavailable'
                        : place.hours,
                    showChevron: false,
                  ),
                  BffListRow(
                    icon: Icons.phone_outlined,
                    title: 'Contact',
                    subtitle: place.contact.trim().isEmpty
                        ? 'Contact unavailable'
                        : place.contact,
                    showChevron: false,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              BffGroup(
                children: [
                  BffListRow(
                    icon: Icons.star_outline_rounded,
                    title: 'Ratings & reviews',
                    subtitle: !hasRating
                        ? 'Be the first to leave a review'
                        : '${place.rating!.toStringAsFixed(1)} average · ${place.reviewCount} reviews',
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.reviews,
                      arguments: place.id,
                    ),
                  ),
                  BffListRow(
                    icon: Icons.edit_outlined,
                    title: 'Suggest an update',
                    subtitle: 'Update menu, prices, or business info',
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.updateType,
                      arguments: place.id,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Text('Menu', style: AppText.h2),
                  const Spacer(),
                  Text(
                    '${menu.length} ${menu.length == 1 ? 'item' : 'items'}',
                    style: AppText.caption,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_isLoadingMenu && menu.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (menu.isEmpty)
                const BffCard(
                  child: Text('No menu items listed yet.'),
                )
              else
                for (final meal in menu) ...[
                  _MenuItemCard(
                    meal: meal,
                    saved: _controller.isMealSaved(meal.id),
                    onToggleSave: () => _toggleMeal(meal),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({
    required this.meal,
    required this.saved,
    required this.onToggleSave,
  });

  final Meal meal;
  final bool saved;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PhotoBox(width: 64, height: 64, imageUrl: meal.imageUrl),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  style: AppText.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(meal.category, style: AppText.caption),
                const SizedBox(height: 4),
                Text('₱${formatPrice(meal.price)}', style: AppText.price),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              saved ? Icons.bookmark : Icons.bookmark_border,
              color: saved ? AppColors.primary : AppColors.textMuted,
            ),
            tooltip: saved ? 'Remove saved meal' : 'Save meal',
            onPressed: onToggleSave,
          ),
        ],
      ),
    );
  }
}