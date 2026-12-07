import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/sample_data.dart';
import '../../data/supabase_client.dart';
import '../map/services/location_service.dart';
import 'search_controller.dart';
import 'search_models.dart';
import 'search_service.dart';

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
  final _controller = BffSearchController();
  final _cravingController = TextEditingController();
  final _budgetController = TextEditingController();

  late SearchField _activeField =
      widget.initialField == SearchField.none ? SearchField.craving : widget.initialField;
  String? _budgetError;
  bool _showLocationOffBanner = false;

  String get _firstName {
    final name = _appState.currentUser?.name.trim() ?? '';
    return name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
  }

  @override
  void initState() {
    super.initState();
    _cravingController.addListener(_onInputChanged);
    _budgetController.addListener(_onInputChanged);
    if (SearchService.isConfigured || isSupabaseInitialized) {
      unawaited(_controller.refreshCatalog(force: true));
    }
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
        await LocationService.instance.requestPermission();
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
    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: const BffAppBar(title: 'Search'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _appState,
          builder: (context, _) {
            final locationOn = _appState.locationAllowed(_appState.userKey) ?? true;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                Text(
                  'Hi, $_firstName!',
                  style: AppText.h1.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: locationOn ? AppColors.primary : AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      locationOn ? sampleCurrentArea : 'Location off',
                      style: locationOn
                          ? AppText.body
                          : AppText.body.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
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
                const SizedBox(height: AppSpacing.sm),
                if (_budgetError != null)
                  BffErrorText(_budgetError!)
                else if (_activeField == SearchField.craving)
                  Text(
                    'Type a food name or category, e.g., silog, rice meals.',
                    style: AppText.caption,
                  )
                else if (_activeField == SearchField.budget)
                  Text(
                    'Budget per meal, in pesos.',
                    style: AppText.caption,
                  ),
                const SizedBox(height: AppSpacing.lg),
                if (_showLocationOffBanner) ...[
                  _LocationOffCard(onOpenSettings: _openLocationPrompt),
                  const SizedBox(height: AppSpacing.lg),
                ],
                BffButton(
                  label: 'Search',
                  onPressed: _submitSearch,
                ),
              ],
            );
          },
        ),
      ),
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
                  style: AppText.bodyMedium,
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