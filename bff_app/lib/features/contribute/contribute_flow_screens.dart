import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'contribute_state.dart';

/// KE-01 Contribute.
class ContributeScreen extends StatelessWidget {
  const ContributeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Contribute'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              'What would you like to do?',
              style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Help fellow students find budget-friendly meals near campus.',
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            BffGroup(
              children: [
                BffListRow(
                  icon: Icons.add_business_outlined,
                  title: 'Add a new establishment',
                  subtitle: 'Submit a karinderya, food stall, or eatery not in BFF yet',
                  onTap: () => Navigator.pushNamed(context, Routes.newListing),
                ),
                BffListRow(
                  icon: Icons.edit_note_outlined,
                  title: 'Update an existing one',
                  subtitle: 'Update menu items, meal prices, or business hours/info',
                  onTap: () => Navigator.pushNamed(context, Routes.selectEstablishment),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            BffCard(
              color: AppColors.primaryLight,
              borderColor: AppColors.primary.withValues(alpha: 0.25),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'All contributions are reviewed by an admin before going live. You can track their status in My submissions.',
                      style: AppText.caption.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// KE-02 Select establishment.
class SelectEstablishmentScreen extends StatefulWidget {
  const SelectEstablishmentScreen({super.key});

  @override
  State<SelectEstablishmentScreen> createState() => _SelectEstablishmentScreenState();
}

class _SelectEstablishmentScreenState extends State<SelectEstablishmentScreen> {
  final _state = ContributeState.instance;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _state.loadEstablishments(force: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Select establishment'),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.lg,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: BffInput(
                hint: 'Search place name or street...',
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _state,
                builder: (context, _) {
                  if (_state.loadingEstablishments && _state.establishments.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    );
                  }

                  final filtered = _state.establishments.where((e) {
                    if (_query.isEmpty) return true;
                    return e.name.toLowerCase().contains(_query) ||
                        e.address.toLowerCase().contains(_query) ||
                        e.type.toLowerCase().contains(_query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: SingleChildScrollView(
                        child: EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'No matching place',
                          message: 'Can’t find it? You can add it as a new establishment.',
                          buttonLabel: 'Add new establishment',
                          onButton: () => Navigator.pushNamed(context, Routes.newListing),
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _state.loadEstablishments(force: true),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        0,
                        AppSpacing.screenPadding,
                        AppSpacing.xl,
                      ),
                      children: [
                        BffGroup(
                          children: [
                            for (final place in filtered)
                              BffListRow(
                                icon: Icons.storefront_outlined,
                                title: place.name,
                                subtitle: place.address.isNotEmpty
                                    ? '${place.type} · ${place.address}'
                                    : place.type,
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  Routes.updateType,
                                  arguments: place,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// KE-03 Update type (Menu, Prices, Business info).
/// Accepts either an [EstablishmentOption] (from KE-02) or a [String] place ID
/// (from RJ-09 "Suggest an update").
class UpdateTypeScreen extends StatefulWidget {
  const UpdateTypeScreen({super.key});

  @override
  State<UpdateTypeScreen> createState() => _UpdateTypeScreenState();
}

class _UpdateTypeScreenState extends State<UpdateTypeScreen> {
  EstablishmentOption? _place;
  bool _loading = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is EstablishmentOption) {
      _place = args;
    } else if (args is String && args.trim().isNotEmpty) {
      _resolveById(args.trim());
    } else {
      _place = ContributeState.instance.establishments.isNotEmpty
          ? ContributeState.instance.establishments.first
          : const EstablishmentOption(
              id: 'sample-1',
              name: "Aling Nena's Karinderya",
              type: 'Karinderya',
              address: 'P. Noval St., Sampaloc',
              hours: '7:00 AM – 8:00 PM',
              contact: '',
              priceRange: '₱20–₱89',
            );
    }
  }

  Future<void> _resolveById(String placeId) async {
    final cached = ContributeState.instance.findEstablishmentById(placeId);
    if (cached != null) {
      setState(() => _place = cached);
      return;
    }

    setState(() => _loading = true);
    await ContributeState.instance.loadEstablishments(force: true);
    if (!mounted) return;

    final found = ContributeState.instance.findEstablishmentById(placeId);
    setState(() {
      _loading = false;
      _place = found ??
          EstablishmentOption(
            id: placeId,
            name: 'Establishment',
            type: 'Karinderya',
            address: '',
            hours: '',
            contact: '',
            priceRange: '',
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Update'),
        body: _loading || place == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  BffCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.storefront_outlined,
                              size: 20, color: AppColors.primary),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(place.name,
                                  style: AppText.bodyMedium
                                      .copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                place.address.isNotEmpty
                                    ? place.address
                                    : place.type,
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'What needs updating?',
                    style:
                        AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  BffGroup(
                    children: [
                      BffListRow(
                        icon: Icons.format_list_bulleted,
                        title: 'Menu',
                        subtitle: 'Add new dishes or update existing menu items',
                        onTap: () => Navigator.pushNamed(
                            context, Routes.updateMenu,
                            arguments: place),
                      ),
                      BffListRow(
                        icon: Icons.sell_outlined,
                        title: 'Prices',
                        subtitle: 'Report updated meal prices',
                        onTap: () => Navigator.pushNamed(
                            context, Routes.updatePrices,
                            arguments: place),
                      ),
                      BffListRow(
                        icon: Icons.info_outline,
                        title: 'Business info',
                        subtitle:
                            'Update opening hours, address, or contact number',
                        onTap: () => Navigator.pushNamed(
                            context, Routes.updateInfo,
                            arguments: place),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

/// KE-09 Review before submit.
class ReviewSubmissionDraftScreen extends StatefulWidget {
  const ReviewSubmissionDraftScreen({super.key});

  @override
  State<ReviewSubmissionDraftScreen> createState() => _ReviewSubmissionDraftScreenState();
}

class _ReviewSubmissionDraftScreenState extends State<ReviewSubmissionDraftScreen> {
  bool _submitting = false;

  ContributionDraft _resolveDraft(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ContributionDraft) return args;
    return const ContributionDraft(
      kind: ContributionKind.newListing,
      placeName: 'Sample Karinderya',
      rows: [
        ContributionPayloadRow(label: 'Name', submittedValue: 'Sample Karinderya'),
      ],
    );
  }

  Future<void> _submit(ContributionDraft draft) async {
    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      await ContributeState.instance.submitDraft(draft);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        Routes.submitted,
        (route) => route.settings.name == Routes.home || route.settings.name == Routes.account,
        arguments: draft,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showBffToast(context, 'Failed to submit: $e', icon: Icons.error_outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _resolveDraft(context);
    final hasCurrent = draft.hasCurrentColumn;
    final headerStyle = AppText.caption.copyWith(fontWeight: FontWeight.w600);
    final cellStyle = AppText.body.copyWith(fontSize: 13);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Review'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            BffCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(draft.kind.icon, size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.kind.label,
                          style: AppText.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          draft.placeName,
                          style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              draft.kind.sectionTitle,
              style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    color: AppColors.screen,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: hasCurrent ? 5 : 3,
                          child: Text(draft.kind.primaryColumnTitle, style: headerStyle),
                        ),
                        if (hasCurrent) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(flex: 2, child: Text('Current', style: headerStyle)),
                        ],
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          flex: hasCurrent ? 2 : 5,
                          child: Text('Submitted', style: headerStyle),
                        ),
                      ],
                    ),
                  ),
                  for (final row in draft.rows) ...[
                    const Divider(height: 1, thickness: 1, color: AppColors.border),
                    Container(
                      color: row.changed ? AppColors.primaryLight : AppColors.surface,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            flex: hasCurrent ? 5 : 3,
                            child: Text(row.label, style: cellStyle),
                          ),
                          if (hasCurrent) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: Text(
                                row.currentValue ?? '—',
                                style: cellStyle.copyWith(color: AppColors.textMuted),
                              ),
                            ),
                          ],
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            flex: hasCurrent ? 2 : 5,
                            child: Text(
                              row.submittedValue,
                              style: cellStyle.copyWith(
                                fontWeight: FontWeight.w600,
                                color: row.changed ? AppColors.primary : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            BffButton(
              label: _submitting ? 'Submitting...' : 'Submit',
              onPressed: _submitting ? null : () => _submit(draft),
            ),
            const SizedBox(height: AppSpacing.sm),
            BffButton(
              label: 'Edit',
              kind: BffButtonKind.secondary,
              onPressed: _submitting ? null : () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// KE-10 Submitted confirmation.
class SubmittedScreen extends StatelessWidget {
  const SubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final placeName = args is ContributionDraft ? args.placeName : 'your contribution';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      size: 38,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Thanks for contributing!',
                  textAlign: TextAlign.center,
                  style: AppText.h1.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your submission for $placeName is now pending review. We’ll notify you once an admin checks it.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xxl),
                BffButton(
                  label: 'Track in My submissions',
                  onPressed: () => Navigator.pushReplacementNamed(context, Routes.mySubmissions),
                ),
                const SizedBox(height: AppSpacing.sm),
                BffButton(
                  label: 'Back to Home',
                  kind: BffButtonKind.secondary,
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(context, Routes.home, (_) => false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}