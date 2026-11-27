import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/sample_data.dart';
import 'auth_service.dart';

/// KB-05 Location permission, KB-06 Home (location on), KB-07 Home (location off).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _appState = AppState.instance;
  bool _dialogOpen = false;

  AuthUser? get _user => AuthService.instance.currentUser;

  /// Key for per-user answers. Falls back to a shared key when nobody is
  /// signed in (e.g. opening /home directly during development).
  String get _userKey => _user?.email ?? '_guest';

  String get _firstName {
    final name = _user?.name.trim() ?? '';
    return name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
  }

  @override
  void initState() {
    super.initState();
    // KB-05: ask once per user, right after their first login.
    if (_appState.locationAllowed(_userKey) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _askLocation();
      });
    }
  }

  Future<void> _askLocation() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final allowed = await showBffDialog(
      context,
      icon: Icons.location_on_outlined,
      title: 'Allow BFF to access this device’s location?',
      message: 'We use it to show nearby karinderyas and center the map on you.',
      cancelLabel: 'Don’t allow',
      confirmLabel: 'Allow',
    );
    _dialogOpen = false;
    if (!mounted) return;

    final previous = _appState.locationAllowed(_userKey);
    // Dismissing the first prompt counts as "Don't allow" so it isn't asked
    // again; dismissing a re-prompt keeps the earlier answer.
    _appState.setLocationAllowed(_userKey, allowed ?? previous ?? false);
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
            listenable: _appState,
            builder: (context, _) {
              // Until the user answers, show the "on" layout behind the dialog.
              final locationOn = _appState.locationAllowed(_userKey) ?? true;
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  _Header(
                    firstName: _firstName,
                    locationOn: locationOn,
                    hasUnread: sampleHasUnreadNotifications,
                    onBellTap: () => Navigator.pushNamed(context, Routes.notifications),
                  ),
                  const SizedBox(height: AppSpacing.xl + AppSpacing.xs),
                  Text('What are you eating today?', style: AppText.body.copyWith(fontSize: 16, color: AppColors.textMuted)),
                  const SizedBox(height: AppSpacing.md),
                  CombinedSearch(
                    onTapCraving: () => Navigator.pushNamed(context, Routes.search),
                    onTapBudget: () => Navigator.pushNamed(context, Routes.search),
                  ),
                  const SizedBox(height: AppSpacing.xl),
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
              child: Text('See map', style: AppText.button.copyWith(color: AppColors.primary)),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      for (final place in sampleNearbyPlaces) ...[
        PlaceCard(
          name: place.name,
          type: place.type,
          distance: place.distance,
          rating: place.rating,
          priceRange: place.priceRange,
          imageUrl: place.imageUrl,
          onTap: () => Navigator.pushNamed(context, Routes.establishment, arguments: place),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  /// KB-07
  List<Widget> _locationOff(BuildContext context) {
    return [
      _LocationOffBanner(onTap: _askLocation),
      const SizedBox(height: AppSpacing.xl),
      Text('Browse by category', style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: AppSpacing.lg),
      _CategoryGrid(
        onTap: (category) => Navigator.pushNamed(context, Routes.category, arguments: category),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.firstName, required this.locationOn, required this.hasUnread, required this.onBellTap});

  final String firstName;
  final bool locationOn;
  final bool hasUnread;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    final locationColor = locationOn ? AppColors.primary : AppColors.textMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 16, color: locationColor),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      locationOn ? sampleCurrentArea : 'Location off',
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
                  Positioned(
                    top: 9,
                    right: 10,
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.md + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Location is off', style: AppText.bodyMedium),
                    const SizedBox(height: 2),
                    Text('Search above, or browse by category.', style: AppText.caption),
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
  const _CategoryGrid({required this.onTap});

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
      for (var i = 0; i < sampleCategories.length; i += columns)
        sampleCategories.sublist(i, (i + columns).clamp(0, sampleCategories.length)),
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
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: Icon(icon, size: 22, color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(label, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
