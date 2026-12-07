import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/search_controller.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/services/search_service.dart';
import 'package:bff_app/views/screens/search/search_widgets.dart';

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
        SearchService.isConfigured || SearchService.isSupabaseReady;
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
        saved ? 'Saved to favorites' : 'Removed place from saved',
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

  /// Crossfades skeleton → details (or → "Place not found").
  @override
  Widget build(BuildContext context) {
    return BffFadeSwitcher(
      stateKey: _isLoading && _place == null
          ? 'loading'
          : _place == null
              ? 'missing'
              : 'place',
      child: _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    if (_isLoading && _place == null) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: const BffAppBar(title: ''),
        body: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xxl,
          ),
          children: const [SkeletonEstablishment()],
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
    final metaParts = [
      if (place.distanceLabel.trim().isNotEmpty) place.distanceLabel.trim(),
      if (place.hours.trim().isNotEmpty) place.hours.trim(),
    ];
    final hasRating = place.rating != null && place.reviewCount > 0;

    return ListenableBuilder(
      listenable: BffSearchController.savedListenable,
      builder: (context, _) {
        final placeSaved = _controller.isPlaceSaved(place.id);

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: const BffAppBar(title: ''),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.lg,
              AppSpacing.screenPadding,
              AppSpacing.xxl,
            ),
            children: [
              PhotoBox.cover(
                width: double.infinity,
                height: 150,
                imageUrl: place.imageUrl,
                name: place.name,
                radius: AppSpacing.radiusMd,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(place.name, style: AppText.h1.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  StarRating(rating: hasRating ? place.rating! : 0, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    !hasRating
                        ? 'No reviews yet'
                        : '${place.rating!.toStringAsFixed(1)} · ${place.reviewCount} reviews',
                    style: rjMetaStyle.copyWith(fontSize: 15),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  if (place.type.trim().isNotEmpty) ...[
                    RjChip(label: place.type.trim()),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  if (metaParts.isNotEmpty)
                    Expanded(
                      child: Text(
                        metaParts.join(' · '),
                        style: rjMetaStyle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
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
                    child: _SaveButton(
                      saved: placeSaved,
                      onPressed: () => _togglePlace(place),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Full menu', style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xs),
              BffFadeSwitcher(
                stateKey: _isLoadingMenu && menu.isEmpty
                    ? 'loading'
                    : menu.isEmpty
                        ? 'empty'
                        : 'menu',
                child: _isLoadingMenu && menu.isEmpty
                    ? const SkeletonMenuRows(count: 4)
                    : menu.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                            child: Text('No menu items listed yet.', style: rjMetaStyle),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < menu.length; i++) ...[
                                _MenuRow(
                                  meal: menu[i],
                                  saved: _controller.isMealSaved(menu[i].id),
                                  onToggleSave: () => _toggleMeal(menu[i]),
                                ),
                                if (i < menu.length - 1)
                                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                              ],
                            ],
                          ),
              ),
              const SizedBox(height: AppSpacing.lg),
              BffGroup(
                children: [
                  BffListRow(
                    icon: Icons.star_outline_rounded,
                    title: 'Ratings & reviews',
                    subtitle: !hasRating
                        ? 'Be the first to leave a review'
                        : 'See all ${place.reviewCount} reviews',
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.reviews,
                      arguments: place.id,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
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
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    Routes.updateType,
                    arguments: place.id,
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(
                    'Suggest an update',
                    style: AppText.button.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// RJ-09 "Save place" (orange outline) / RJ-10 "Saved" (light orange fill).
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saved, required this.onPressed});

  final bool saved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: saved ? AppColors.primaryLight : AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(saved ? Icons.bookmark : Icons.bookmark_border, size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  saved ? 'Saved' : 'Save place',
                  overflow: TextOverflow.ellipsis,
                  style: AppText.button.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// RJ-09 menu row: photo, name, green price, bookmark. Divided by thin lines.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.meal,
    required this.saved,
    required this.onToggleSave,
  });

  final Meal meal;
  final bool saved;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          PhotoBox.meal(width: 56, height: 56, imageUrl: meal.imageUrl, category: meal.category),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              meal.name,
              style: AppText.body.copyWith(fontSize: 15),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            '₱${formatPrice(meal.price)}',
            style: AppText.price.copyWith(fontWeight: FontWeight.w700),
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