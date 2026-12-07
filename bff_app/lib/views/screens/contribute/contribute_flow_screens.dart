import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/contribute_controller.dart';
import 'package:bff_app/models/contribution.dart';
import 'package:bff_app/views/screens/contribute/contribute_widgets.dart';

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
            const ContributeHeading(
              title: 'What would you like to do?',
              subtitle: 'Nothing goes public until an admin approves it.',
            ),
            const SizedBox(height: AppSpacing.lg),
            ContributeOptionCard(
              icon: Icons.add,
              title: 'Add a new establishment',
              subtitle: 'A karinderya, food stall or small restaurant not in BFF yet',
              onTap: () => Navigator.pushNamed(context, Routes.newListing),
            ),
            const SizedBox(height: AppSpacing.md),
            ContributeOptionCard(
              icon: Icons.edit_outlined,
              title: 'Update an existing one',
              subtitle: 'Menu, prices or business info',
              onTap: () => Navigator.pushNamed(context, Routes.selectEstablishment),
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
              child: ContributeSearchField(
                hint: 'Search establishments',
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _state,
                builder: (context, _) => BffFadeSwitcher(
                  stateKey: _state.loadingEstablishments && _state.establishments.isEmpty ? 'loading' : 'list',
                  child: Builder(builder: (context) {
                  if (_state.loadingEstablishments && _state.establishments.isEmpty) {
                    return ListView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        0,
                        AppSpacing.screenPadding,
                        AppSpacing.xl,
                      ),
                      children: const [SkeletonListGroup(count: 5)],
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
                                title: place.name,
                                subtitle: placeSubtitle(place.type, place.address),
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
                  }),
                ),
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
        body: BffFadeSwitcher(
          stateKey: _loading || place == null ? 'loading' : 'loaded',
          child: _loading || place == null
            ? ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: const [
                  Shimmer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(height: 84, radius: AppSpacing.radiusMd),
                        SizedBox(height: AppSpacing.lg),
                        SkeletonLine(width: 220, height: 16),
                        SizedBox(height: AppSpacing.md),
                        SkeletonList(item: SkeletonListRow(), count: 3),
                      ],
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  PlaceHeaderCard(
                    name: place.name,
                    type: place.type,
                    address: place.address,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'What do you want to update?',
                    style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ContributeOptionCard(
                    icon: Icons.format_list_bulleted,
                    title: 'Menu',
                    subtitle: 'Add, edit or remove dishes',
                    onTap: () => Navigator.pushNamed(
                        context, Routes.updateMenu,
                        arguments: place),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ContributeOptionCard(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Prices',
                    subtitle: 'Change dish prices',
                    onTap: () => Navigator.pushNamed(
                        context, Routes.updatePrices,
                        arguments: place),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ContributeOptionCard(
                    icon: Icons.info_outline,
                    title: 'Business info',
                    subtitle: 'Address, hours, contact',
                    onTap: () => Navigator.pushNamed(
                        context, Routes.updateInfo,
                        arguments: place),
                  ),
                ],
              ),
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
    // Display only: the mockup lists just the items that changed.
    // New listings: "Sample dish" repeats the first entry of "Dishes" (kept in
    // the payload for older readers), so it isn't listed twice here.
    final shownRows =
        draft.rows.withoutDuplicateSampleDish().where((r) => r.changed).toList();
    final isMealDiff = draft.kind == ContributionKind.priceChange ||
        draft.kind == ContributionKind.menuUpdate;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Review'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            const ContributeHeading(
              title: 'Check your entry',
              subtitle: 'Make sure everything is correct before you submit.',
            ),
            const SizedBox(height: AppSpacing.lg),
            BffGroup(
              children: [
                _ReviewStackedRow(label: 'Establishment', value: draft.placeName),
                _ReviewStackedRow(label: 'Update type', value: draft.kind.label),
                for (final row in shownRows)
                  isMealDiff
                      ? _ReviewInlineRow(row: row)
                      : _ReviewStackedRow(
                          label: row.label,
                          value: row.displayValue,
                          previous: row.currentValue,
                        ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: BffButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    kind: BffButtonKind.secondary,
                    onPressed: _submitting ? null : () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: BffButton(
                    label: _submitting ? 'Submitting...' : 'Submit',
                    onPressed: _submitting ? null : () => _submit(draft),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// KE-09 row: label on top, muted value below. With [previous], shows
/// "old → new" with the new value in green.
class _ReviewStackedRow extends StatelessWidget {
  const _ReviewStackedRow({required this.label, required this.value, this.previous});

  final String label;
  final String value;
  final String? previous;

  @override
  Widget build(BuildContext context) {
    final prev = previous;
    final showDiff = prev != null && prev != '—' && prev.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.body.copyWith(fontSize: 15)),
            const SizedBox(height: 2),
            if (showDiff)
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: prev, style: AppText.caption.copyWith(fontSize: 13)),
                    TextSpan(text: '  →  ', style: AppText.caption.copyWith(fontSize: 13)),
                    TextSpan(
                      text: value,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(value, style: AppText.caption.copyWith(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// KE-09 meal row: dish name on the left, "₱65 → ₱70" in green on the right.
class _ReviewInlineRow extends StatelessWidget {
  const _ReviewInlineRow({required this.row});

  final ContributionPayloadRow row;

  @override
  Widget build(BuildContext context) {
    final current = row.currentValue;
    final hasCurrent = current != null && current != '—' && current.isNotEmpty;
    final priceStyle = AppText.price.copyWith(fontSize: 15, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(row.label, style: AppText.body.copyWith(fontSize: 15))),
          const SizedBox(width: AppSpacing.sm),
          Text.rich(
            TextSpan(
              children: [
                if (hasCurrent) ...[
                  TextSpan(text: current, style: priceStyle),
                  TextSpan(
                    text: ' → ',
                    style: AppText.caption.copyWith(color: AppColors.secondary),
                  ),
                ] else
                  TextSpan(
                    text: 'New  ',
                    style: AppText.caption.copyWith(color: AppColors.secondary),
                  ),
                TextSpan(text: row.submittedValue, style: priceStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// KE-10 Submitted confirmation.
class SubmittedScreen extends StatelessWidget {
  const SubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      size: 46,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Thanks for contributing!',
                  textAlign: TextAlign.center,
                  style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Your submission is waiting for admin review. We’ll notify you once it’s checked.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(fontSize: 15, height: 22 / 15, color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                const Center(child: StatusBadge(SubmissionStatus.pending)),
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