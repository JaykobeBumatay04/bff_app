import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../home/home_controller.dart';
import '../home/nearby_places_controller.dart';
import '../home/notification_controller.dart';

/// KB-05 Location permission, KB-06 Home (location on), KB-07 Home (location off).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _home = HomeController.instance;
  final _notifications = NotificationController.instance;
  final _nearbyPlaces = NearbyPlacesController();
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
    // Loads notifications for the bell dot, after the first frame so the
    // controller doesn't notify listeners mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notifications.load();
    });
  }

  /// KB-05: ask once per user, right after their first login. A saved answer
  /// (from an earlier session) skips the dialog.
  Future<void> _initLocation() async {
    await _home.restoreLocationAnswer();
    if (!mounted) return;
    if (_home.needsLocationPrompt) {
      _askLocation();
    } else {
      _loadNearbyIfAllowed();
    }
  }

  @override
  void dispose() {
    _nearbyPlaces.dispose();
    super.dispose();
  }

  /// Starts loading nearby places once the user has allowed location, so the
  /// OS permission prompt never appears on top of the KB-05 dialog.
  void _loadNearbyIfAllowed() {
    if (!_home.needsLocationPrompt && _home.locationOn) _nearbyPlaces.load();
  }

  Future<void> _askLocation() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final allowed = await _showLocationDialog(context);
    _dialogOpen = false;
    if (!mounted) return;
    _home.answerLocation(allowed);
    _loadNearbyIfAllowed();
  }

  void _onTabTap(BffTab tab) {
    final route = switch (tab) {
      BffTab.home => null,
      BffTab.map => Routes.map,
      BffTab.saved => Routes.saved,
      BffTab.account => Routes.account,
    };
    if (route != null) Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        bottomNavigationBar: BffBottomNav(current: BffTab.home, onTap: _onTabTap),
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: Listenable.merge([_home, _notifications, _nearbyPlaces]),
            builder: (context, _) {
              final locationOn = _home.locationOn;
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.lg,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  _Header(
                    firstName: _home.firstName,
                    area: _home.currentArea,
                    locationOn: locationOn,
                    hasUnread: _notifications.bellDot,
                    onBellTap: () => Navigator.pushNamed(context, Routes.notifications),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('What are you eating today?', style: AppText.body.copyWith(fontSize: 16, color: AppColors.textMuted)),
                  const SizedBox(height: AppSpacing.sm),
                  CombinedSearch(
                    onTapCraving: () => Navigator.pushNamed(context, Routes.search),
                    onTapBudget: () => Navigator.pushNamed(context, Routes.search),
                  ),
                  const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
                  if (locationOn) ..._nearby(context) else ..._locationOff(context),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// KB-06
  List<Widget> _nearby(BuildContext context) {
    return [
      Text('Nearby places', style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
      Row(
        children: [
          Expanded(child: Text('Within 2 km of you', style: AppText.body.copyWith(color: AppColors.textMuted))),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onTabTap(BffTab.map),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text('See map', style: AppText.button.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ),
        ],
      ),
      // The "See map" tap padding already adds 4 below the subtitle.
      const SizedBox(height: AppSpacing.md),
      BffFadeSwitcher(
        stateKey: _nearbyPlaces.isLoading
            ? 'loading'
            : _nearbyPlaces.nearby.isEmpty
                ? 'empty'
                : 'list',
        child: _nearbyPlaces.isLoading
            ? const SkeletonList(item: SkeletonPlaceCard(), count: 4)
            : _nearbyPlaces.nearby.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Text(
                      'No places within 2 km of you yet.',
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.textMuted),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in _nearbyPlaces.nearby) ...[
                        PlaceCard(
                          name: item.establishment.name,
                          type: item.establishment.type,
                          distance: item.formattedDistance,
                          rating: _ratingOf(item.establishment.rating, item.establishment.reviewCount),
                          priceRange: item.establishment.priceRange.isEmpty ? null : item.establishment.priceRange,
                          imageUrl: item.establishment.imageUrl,
                          onTap: () => Navigator.pushNamed(
                            context,
                            Routes.establishment,
                            arguments: item.establishment.id,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
      ),
    ];
  }

  /// Unreviewed places come back with rating 0; show no stars rather than 0.
  static double? _ratingOf(double rating, int reviewCount) =>
      rating > 0 && reviewCount > 0 ? rating : null;

  /// KB-07
  List<Widget> _locationOff(BuildContext context) {
    return [
      _LocationOffBanner(onTap: _askLocation),
      const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
      Text('Browse by category', style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
      _CategoryGrid(
        categories: _home.categories,
        onTap: (category) => Navigator.pushNamed(context, Routes.category, arguments: category),
      ),
    ];
  }
}

/// KB-05 location dialog. Same behaviour as showBffDialog (true = Allow,
/// false = Don't allow, null = dismissed), drawn locally to match the mockup:
/// 64px icon circle, radius 20, bold title, 12 between title and message.
Future<bool?> _showLocationDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSheet)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                child: const Icon(Icons.location_on_outlined, size: 30, color: AppColors.primary),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Allow BFF to access this device’s location?',
                style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'We use it to show nearby karinderyas and center the map on you.',
                style: AppText.body.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: BffButton(
                      label: 'Don’t allow',
                      kind: BffButtonKind.secondary,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: BffButton(label: 'Allow', onPressed: () => Navigator.pop(ctx, true)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.firstName,
    required this.area,
    required this.locationOn,
    required this.hasUnread,
    required this.onBellTap,
  });

  final String firstName;
  final String area;
  final bool locationOn;
  final bool hasUnread;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    final locationColor = locationOn ? AppColors.primary : AppColors.textMuted;
    return Row(
      // KB-06: the bell is centred on the greeting + location block.
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $firstName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.h1.copyWith(fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 16, color: locationColor),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      locationOn ? area : 'Location off',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: locationOn ? AppText.body : AppText.body.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        _BellButton(hasUnread: hasUnread, onTap: onBellTap),
      ],
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.hasUnread, required this.onTap});

  final bool hasUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hasUnread ? 'Notifications, unread' : 'Notifications',
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_outlined, size: 22, color: AppColors.textPrimary),
                if (hasUnread)
                  // Sits on the bell's top-right shoulder (KB-06).
                  Positioned(
                    top: 11,
                    right: 14,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationOffBanner extends StatelessWidget {
  const _LocationOffBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 20, color: AppColors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Location is off', style: AppText.bodyMedium),
                    const SizedBox(height: 2),
                    Text('Search above, or browse by category.', style: AppText.caption.copyWith(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories, required this.onTap});

  final List<String> categories;
  final ValueChanged<String> onTap;

  static const Map<String, IconData> _icons = {
    'Rice meals': Icons.restaurant,
    'Ulam': Icons.restaurant,
    'Silog': Icons.restaurant,
    'Merienda': Icons.schedule,
    'Drinks': Icons.local_cafe_outlined,
    'Other': Icons.format_list_bulleted,
  };

  @override
  Widget build(BuildContext context) {
    const columns = 3;
    final rows = <List<String>>[
      for (var i = 0; i < categories.length; i += columns)
        categories.sublist(i, (i + columns).clamp(0, categories.length)),
    ];
    return Column(
      children: [
        for (final row in rows) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: i < row.length
                      ? _CategoryTile(
                          label: row[i],
                          icon: _icons[row[i]] ?? Icons.restaurant,
                          onTap: () => onTap(row[i]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            BffCard(
              onTap: onTap,
              // 18 + 44 + 18 = 80 tall, as in KB-07.
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: Icon(icon, size: 22, color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
