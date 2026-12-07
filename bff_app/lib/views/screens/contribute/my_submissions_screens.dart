import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/views/screens/contribute/contribute_form_screens.dart';
import 'package:bff_app/controllers/contribute_controller.dart';
import 'package:bff_app/models/contribution.dart';
import 'package:bff_app/views/screens/contribute/contribute_widgets.dart';

/// KE-11 My submissions.
class MySubmissionsScreen extends StatefulWidget {
  const MySubmissionsScreen({super.key});

  @override
  State<MySubmissionsScreen> createState() => _MySubmissionsScreenState();
}

class _MySubmissionsScreenState extends State<MySubmissionsScreen> {
  final _state = ContributeState.instance;

  /// On-screen filter only; null = All.
  SubmissionStatus? _filter;

  static const _filters = <(String, SubmissionStatus?)>[
    ('All', null),
    ('Pending', SubmissionStatus.pending),
    ('Approved', SubmissionStatus.approved),
    ('Rejected', SubmissionStatus.rejected),
    ('Changes requested', SubmissionStatus.changesRequested),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _state.loadMySubmissions(force: true);
        _state.loadEstablishments();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'My submissions'),
        body: ListenableBuilder(
          listenable: _state,
          builder: (context, _) {
            final loading = _state.loadingSubmissions && _state.mySubmissions.isEmpty;
            final failed = _state.submissionsError != null && _state.mySubmissions.isEmpty;
            return BffFadeSwitcher(
              stateKey: loading
                  ? 'loading'
                  : failed
                      ? 'error'
                      : _state.mySubmissions.isEmpty
                          ? 'empty'
                          : 'list',
              child: _body(context),
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_state.loadingSubmissions && _state.mySubmissions.isEmpty) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: const [
          Shimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SkeletonBox(width: 52, height: 32, radius: AppSpacing.radiusFull),
                    SizedBox(width: AppSpacing.sm),
                    SkeletonBox(width: 76, height: 32, radius: AppSpacing.radiusFull),
                    SizedBox(width: AppSpacing.sm),
                    SkeletonBox(width: 86, height: 32, radius: AppSpacing.radiusFull),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                SkeletonListGroup(count: 5),
              ],
            ),
          ),
        ],
      );
    }

    if (_state.submissionsError != null && _state.mySubmissions.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load submissions',
            message: _state.submissionsError!,
            buttonLabel: 'Retry',
            onButton: () => _state.loadMySubmissions(force: true),
          ),
        ),
      );
    }

    final items = _state.mySubmissions;
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No submissions yet',
            message: 'Contribute a new place or menu update to see it tracked here.',
            buttonLabel: 'Contribute now',
            onButton: () => Navigator.pushNamed(context, Routes.contribute),
          ),
        ),
      );
    }

    final shown = _filter == null
        ? items
        : items.where((s) => s.status == _filter).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _state.loadMySubmissions(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final (label, status) in _filters) ...[
                  BffChip(
                    label: label,
                    selected: _filter == status,
                    onTap: () => setState(() => _filter = status),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                'No submissions with this status.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.textMuted),
              ),
            )
          else
            BffGroup(
              children: [
                for (final sub in shown)
                  BffListRow(
                    title: sub.placeName,
                    subtitle: '${sub.kind.label} · ${sub.timeAgo}',
                    onTap: () => Navigator.pushNamed(
                      context,
                      Routes.submissionDetail,
                      arguments: sub,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge(sub.status),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(Icons.chevron_right,
                            size: 20, color: AppColors.textMuted),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Submission detail: KE-12 Changes requested, KE-13 Rejected, KE-14 Approved
/// (also used for Pending).
class SubmissionDetailScreen extends StatefulWidget {
  const SubmissionDetailScreen({super.key});

  @override
  State<SubmissionDetailScreen> createState() => _SubmissionDetailScreenState();
}

class _SubmissionDetailScreenState extends State<SubmissionDetailScreen> {
  UserSubmission? _sub;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is UserSubmission) {
      _sub = args;
    } else if (args is AppNotification) {
      // From KB-08 Notifications: load the real submission (null = loading).
      _loadFromNotification(args);
    } else {
      final list = ContributeState.instance.mySubmissions;
      _sub = list.isNotEmpty
          ? list.first
          : const UserSubmission(
              id: 'fallback',
              kind: ContributionKind.priceChange,
              status: SubmissionStatus.pending,
              placeName: "Aling Nena's Karinderya",
              timeAgo: 'Just now',
              rows: [],
            );
    }
  }

  Future<void> _loadFromNotification(AppNotification n) async {
    final loaded = await ContributeState.instance.fetchSubmission(n.submissionId ?? n.id);
    if (!mounted) return;
    setState(() => _sub = loaded ?? _submissionFromNotification(n));
  }

  /// Fallback when the submission can't be loaded: the notification text is
  /// "Place – note", so the place is the title and the rest goes only in
  /// the note card.
  static UserSubmission _submissionFromNotification(AppNotification n) {
    final text = n.message.trim();
    final sep = text.indexOf(' – ');
    final place = sep < 0 ? text : text.substring(0, sep).trim();
    final note = sep < 0 ? '' : text.substring(sep + 3).trim();
    final hasNoteCard = n.status == SubmissionStatus.changesRequested ||
        n.status == SubmissionStatus.rejected;
    return UserSubmission(
      id: n.submissionId ?? n.id,
      kind: ContributionKind.priceChange,
      status: n.status,
      placeName: place.isEmpty ? 'Your submission' : place,
      timeAgo: n.time.isEmpty ? 'Recently' : n.time,
      adminNote: hasNoteCard && note.isNotEmpty ? note : null,
      rows: const [],
    );
  }

  void _editAndResubmit(BuildContext context, UserSubmission sub) {
    final targetRoute = switch (sub.kind) {
      ContributionKind.menuUpdate => Routes.updateMenu,
      ContributionKind.priceChange => Routes.updatePrices,
      ContributionKind.businessInfo => Routes.updateInfo,
      ContributionKind.newListing => Routes.newListing,
    };

    final est = ContributeState.instance.findEstablishmentById(sub.establishmentId);
    Navigator.pushNamed(
      context,
      targetRoute,
      arguments: ResubmitArgs(submission: sub, establishment: est),
    );
  }

  /// Crossfades skeleton → submission.
  @override
  Widget build(BuildContext context) {
    return BffFadeSwitcher(stateKey: _sub == null ? 'loading' : 'loaded', child: _buildPage(context));
  }

  Widget _buildPage(BuildContext context) {
    final sub = _sub;
    if (sub == null) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.screen,
          appBar: const BffAppBar(title: 'Submission'),
          body: ListView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: const [
              Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 120, radius: AppSpacing.radiusMd),
                    SizedBox(height: AppSpacing.lg),
                    SkeletonLine(width: 140, height: 14),
                    SizedBox(height: AppSpacing.md),
                    SkeletonBox(height: 160, radius: AppSpacing.radiusMd),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hasCurrent = sub.hasCurrentColumn;
    final headerStyle = AppText.caption.copyWith(fontWeight: FontWeight.w600);
    final cellStyle = AppText.body.copyWith(fontSize: 13);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Submission'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            BffCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const PhotoBox(width: 48, height: 48, label: '', radius: 10),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sub.placeName,
                              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${sub.kind.label} · submitted ${sub.timeAgo.toLowerCase()}',
                              style: AppText.caption.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StatusBadge(sub.status),
                ],
              ),
            ),
            if (sub.status == SubmissionStatus.approved) ...[
              const SizedBox(height: AppSpacing.md),
              const ContributeNoteCard(
                tone: NoteTone.success,
                title: 'Now live',
                message: 'Your update is now live in the app for all users.',
              ),
            ],
            if (sub.adminNote != null && sub.adminNote!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ContributeNoteCard(
                tone: sub.status == SubmissionStatus.rejected ? NoteTone.error : NoteTone.info,
                title: sub.status == SubmissionStatus.rejected ? 'Reason' : 'Admin note',
                message: sub.adminNote!,
              ),
            ],
            if (sub.rows.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                sub.kind.sectionTitle,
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
                            child: Text(sub.kind.primaryColumnTitle, style: headerStyle),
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
                    for (final row in sub.rows.withoutDuplicateSampleDish()) ...[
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
                                row.displayValue,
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
            ],
            const SizedBox(height: AppSpacing.lg),
            if (sub.status == SubmissionStatus.changesRequested)
              BffButton(
                label: 'Edit and resubmit',
                onPressed: () => _editAndResubmit(context, sub),
              )
            else if (sub.status == SubmissionStatus.approved)
              BffButton(
                label: 'View establishment',
                kind: BffButtonKind.secondary,
                onPressed: () => Navigator.pushNamed(
                  context,
                  Routes.establishment,
                  arguments: (sub.establishmentId != null &&
                          sub.establishmentId!.trim().isNotEmpty)
                      ? sub.establishmentId!.trim()
                      : Place(
                          name: sub.placeName,
                          type: 'Karinderya',
                          distance: 'Near campus',
                          rating: 4.5,
                          priceRange: '₱35–₱95',
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
