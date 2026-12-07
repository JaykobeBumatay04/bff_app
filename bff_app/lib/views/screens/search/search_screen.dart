import 'dart:async';

import 'package:flutter/material.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/controllers/notification_controller.dart';
import 'package:bff_app/controllers/location_controller.dart';
import 'package:bff_app/controllers/search_controller.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/services/search_service.dart';
import 'package:bff_app/views/screens/search/search_widgets.dart';

/// RJ-01 Craving active, RJ-02 Budget active, RJ-03 Budget error,
/// RJ-04 Empty search with location off.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialField = SearchField.craving});

  final SearchField initialField;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _appState = AppState.instance;
  final _notifications = NotificationController.instance;
  final _controller = BffSearchController();
  final _cravingController = TextEditingController();
  final _budgetController = TextEditingController();

  late SearchField _activeField =
      widget.initialField == SearchField.none ? SearchField.craving : widget.initialField;
  String? _budgetError;
  bool _showLocationOffBanner = false;

  String get _firstName {
    final user = _appState.currentUser;
    final name = user?.name.trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    return user?.email.split('@').first ?? '';
  }

  @override
  void initState() {
    super.initState();
    _cravingController.addListener(_onInputChanged);
    _budgetController.addListener(_onInputChanged);
    if (SearchService.isConfigured || SearchService.isSupabaseReady) {
      unawaited(_controller.refreshCatalog(force: true));
    }
    // Bell dot, loaded after the first frame like Home does.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notifications.load();
    });
  }

  @override
  void dispose() {
    _cravingController.removeListener(_onInputChanged);
    _budgetController.removeListener(_onInputChanged);
    _cravingController.dispose();
    _budgetController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    setState(() {
      if (_budgetError != null) _budgetError = null;
      if (_showLocationOffBanner) _showLocationOffBanner = false;
    });
  }

  void _submitSearch([String? _]) {
    final rawCraving = _cravingController.text;
    final rawBudget = _budgetController.text;

    // RJ-04: Both fields empty while location is off.
    if (_controller.isEmptySearchWithLocationOff(
      rawCraving: rawCraving,
      rawBudget: rawBudget,
    )) {
      setState(() {
        _budgetError = null;
        _showLocationOffBanner = true;
        _activeField = SearchField.none;
      });
      return;
    }

    // RJ-03: Budget validation (> ₱0).
    final error = _controller.validateBudgetInput(rawBudget);
    if (error != null) {
      setState(() {
        _budgetError = error;
        _activeField = SearchField.budget;
        _showLocationOffBanner = false;
      });
      return;
    }

    final query = SearchQuery(
      craving: rawCraving.trim(),
      budget: _controller.parseBudget(rawBudget),
    );
    Navigator.pushNamed(context, Routes.results, arguments: query);
  }

  Future<void> _openLocationPrompt() async {
    final allowed = await showBffDialog(
      context,
      icon: Icons.location_on_outlined,
      title: 'Allow BFF to access this device’s location?',
      message: 'We use it to show nearby karinderyas and center the map on you.',
      cancelLabel: 'Don’t allow',
      confirmLabel: 'Allow',
    );
    if (!mounted) return;
    if (allowed == true) {
      _appState.setLocationAllowed(_appState.userKey, true);
      try {
        await LocationController.instance.requestPermission();
      } catch (_) {
        // Ignore if native location provider is unavailable in tests.
      }
      if (!mounted) return;
      setState(() => _showLocationOffBanner = false);
      showBffToast(context, 'Location turned on');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = Navigator.canPop(context);
    return Scaffold(
      backgroundColor: AppColors.screen,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_appState, _notifications]),
          builder: (context, _) {
            final locationOn = _appState.locationAllowed(_appState.userKey) ?? true;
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
                  area: sampleCurrentArea,
                  hasUnread: _notifications.bellDot,
                  onBack: canGoBack ? () => Navigator.maybePop(context) : null,
                  onBellTap: () => Navigator.pushNamed(context, Routes.notifications),
                ),
                const SizedBox(height: AppSpacing.xl),
                CombinedSearch(
                  active: _activeField,
                  craving: _cravingController.text.trim(),
                  budget: _budgetController.text.trim(),
                  cravingController: _cravingController,
                  budgetController: _budgetController,
                  budgetError: _budgetError != null,
                  onTapCraving: () => setState(() {
                    _activeField = SearchField.craving;
                    _showLocationOffBanner = false;
                  }),
                  onTapBudget: () => setState(() {
                    _activeField = SearchField.budget;
                    _showLocationOffBanner = false;
                  }),
                  onSubmitted: _submitSearch,
                ),
                if (_showLocationOffBanner) ...[
                  // RJ-04: the card takes the place of the hint and button.
                  const SizedBox(height: AppSpacing.lg),
                  _LocationOffCard(onOpenSettings: _openLocationPrompt),
                ] else ...[
                  const SizedBox(height: AppSpacing.lg),
                  if (_budgetError != null)
                    _ErrorLine(_budgetError!)
                  else if (_activeField == SearchField.craving)
                    Text(
                      'Type a food name or category, e.g., silog, rice meals.',
                      style: _hintStyle,
                    )
                  else if (_activeField == SearchField.budget)
                    Text('Budget per meal, in pesos.', style: _hintStyle),
                  const SizedBox(height: AppSpacing.lg + AppSpacing.xs),
                  BffButton(
                    label: 'Search',
                    icon: Icons.search,
                    onPressed: _submitSearch,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

TextStyle get _hintStyle => AppText.body.copyWith(color: AppColors.textMuted);

/// RJ-01 to RJ-04 header: greeting, location, bell. A small back arrow on
/// the left keeps the screen escapable on web.
class _Header extends StatelessWidget {
  const _Header({
    required this.firstName,
    required this.locationOn,
    required this.area,
    required this.hasUnread,
    required this.onBellTap,
    this.onBack,
  });

  final String firstName;
  final bool locationOn;
  final String area;
  final bool hasUnread;
  final VoidCallback onBellTap;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final locationColor = locationOn ? AppColors.primary : AppColors.textMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
              width: 28,
              height: 28,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 22,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: onBack,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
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
                      locationOn ? area : 'Location off',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: locationOn
                          ? AppText.body
                          : AppText.body.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        RjBellButton(hasUnread: hasUnread, onTap: onBellTap),
      ],
    );
  }
}

/// RJ-03 error line: red info icon + 14 px red text.
class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.info_outline, size: 16, color: AppColors.error),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(message, style: AppText.body.copyWith(color: AppColors.error)),
        ),
      ],
    );
  }
}

class _LocationOffCard extends StatelessWidget {
  const _LocationOffCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Turn on location to see nearby places, or type a craving to search.',
                  style: AppText.body.copyWith(fontSize: 15, height: 1.35),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          BffButton(
            label: 'Open settings',
            icon: Icons.settings_outlined,
            expand: false,
            small: true,
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
  }
}