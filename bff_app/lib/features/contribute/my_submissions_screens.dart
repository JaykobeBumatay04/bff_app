import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/sample_data.dart';
import 'contribute_form_screens.dart';
import 'contribute_state.dart';

/// KE-11 My submissions.
class MySubmissionsScreen extends StatefulWidget {
  const MySubmissionsScreen({super.key});

  @override
  State<MySubmissionsScreen> createState() => _MySubmissionsScreenState();
}

class _MySubmissionsScreenState extends State<MySubmissionsScreen> {
  final _state = ContributeState.instance;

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
            if (_state.loadingSubmissions && _state.mySubmissions.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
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

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _state.loadMySubmissions(force: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  for (final sub in items) ...[
                    BffCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        Routes.submissionDetail,
                        arguments: sub,
                      ),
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
                            child: Icon(sub.kind.icon, size: 20, color: AppColors.primary),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sub.placeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${sub.kind.label} · ${sub.timeAgo}',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                            StatusBadge(sub.status),                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// KE-12, KE-13, KE-14 Submission detail (Pending, Approved, Changes Requested, Rejected).
class SubmissionDetailScreen extends StatelessWidget {
  const SubmissionDetailScreen({super.key});

  UserSubmission _resolveSubmission(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is UserSubmission) return args;

    // Also supports tapping a notification from KB-08 NotificationsScreen.
    if (args is AppNotification) {
      return UserSubmission(
        id: args.id,
        kind: ContributionKind.priceChange,
        status: args.status,
        placeName: args.message,
        timeAgo: args.time,
        adminNote: args.status == SubmissionStatus.changesRequested ||
                args.status == SubmissionStatus.rejected
            ? args.message
            : null,
        rows: const [],
      );
    }

    final list = ContributeState.instance.mySubmissions;
    if (list.isNotEmpty) return list.first;

    return const UserSubmission(
      id: 'fallback',
      kind: ContributionKind.priceChange,
      status: SubmissionStatus.pending,
      placeName: "Aling Nena's Karinderya",
      timeAgo: 'Just now',
      rows: [],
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

  @override
  Widget build(BuildContext context) {
    final sub = _resolveSubmission(context);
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
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.placeName,
                          style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text('${sub.kind.label} · ${sub.timeAgo}', style: AppText.caption),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(sub.status),                ],
              ),
            ),
            if (sub.adminNote != null && sub.adminNote!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              BffCard(
                color: sub.status == SubmissionStatus.rejected
                    ? const Color(0xFFFFF5F5)
                    : const Color(0xFFE7F5FF),
                borderColor: sub.status == SubmissionStatus.rejected
                    ? AppColors.error.withValues(alpha: 0.3)
                    : AppColors.info.withValues(alpha: 0.3),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.status == SubmissionStatus.rejected
                          ? 'Rejection reason'
                          : 'Admin feedback',
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: sub.status == SubmissionStatus.rejected
                            ? AppColors.error
                            : AppColors.info,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(sub.adminNote!, style: AppText.body),
                  ],
                ),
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
                    for (final row in sub.rows) ...[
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
            ],
            const SizedBox(height: AppSpacing.xl),
            if (sub.status == SubmissionStatus.changesRequested)
              BffButton(
                label: 'Edit and resubmit',
                icon: Icons.edit_outlined,
                onPressed: () => _editAndResubmit(context, sub),
              )
            else if (sub.status == SubmissionStatus.approved)
              BffButton(
                label: 'View establishment',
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