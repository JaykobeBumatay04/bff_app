import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'search_controller.dart';
import 'search_models.dart';

/// RJ-09 Establishment details & RJ-10 Save / unsave meals and places.
class EstablishmentScreen extends StatefulWidget {
  const EstablishmentScreen({super.key});

  @override
  State<EstablishmentScreen> createState() => _EstablishmentScreenState();
}

class _EstablishmentScreenState extends State<EstablishmentScreen> {
  final _controller = BffSearchController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlace(EstablishmentDetail place) {
    final saved = _controller.toggleSavedPlace(place.id);
    showBffToast(
      context,
      saved ? 'Saved place to favorites' : 'Removed place from saved',
      icon: saved ? Icons.bookmark : Icons.bookmark_border,
    );
  }

  void _toggleMeal(Meal meal) {
    final saved = _controller.toggleSavedMeal(meal.id);
    showBffToast(
      context,
      saved ? 'Saved ${meal.name} to favorites' : 'Removed ${meal.name} from saved',
      icon: saved ? Icons.bookmark : Icons.bookmark_border,
    );
  }

  @override
  Widget build(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    final place = _controller.resolveEstablishment(arg);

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

    final menu = _controller.menuForPlace(place.id);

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
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${place.type} · ${place.distanceLabel} · ${place.priceRange}',
                style: AppText.body.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  StarRating(rating: place.rating ?? 0, size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    place.rating == null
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
                        arguments: place.id,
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
                    subtitle: place.address,
                    showChevron: false,
                  ),
                  BffListRow(
                    icon: Icons.schedule,
                    title: 'Operating hours',
                    subtitle: place.hours,
                    showChevron: false,
                  ),
                  BffListRow(
                    icon: Icons.phone_outlined,
                    title: 'Contact',
                    subtitle: place.contact,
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
                    subtitle: (place.reviewCount == 0 || place.rating == null)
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
              if (menu.isEmpty)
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