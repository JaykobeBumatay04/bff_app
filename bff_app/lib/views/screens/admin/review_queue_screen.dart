import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/admin_controller.dart';
import 'package:bff_app/models/admin_submission.dart';
import 'package:bff_app/views/screens/admin/submission_type_icon.dart';

/// JD-01 Review queue, JD-02 Review queue – Empty, JD-07 Action toast.
class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({super.key});

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  final _adminState = AdminState.instance;
  QueueFilter _filter = QueueFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _adminState.load();
    });
  }

  Future<void> _openSubmission(AdminSubmission submission) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final result = await Navigator.pushNamed(
      context,
      Routes.adminReview,
      arguments: submission,
    );
    if (!mounted || result is! String) return;
    showBffToast(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: BffAppBar(
          title: 'Review queue',
          showBack: true,
          onBack: () => Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushReplacementNamed(context, Routes.adminDashboard),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPadding,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < QueueFilter.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    BffChip(
                      label: QueueFilter.values[i].label,
                      selected: _filter == QueueFilter.values[i],
                      onTap: () => setState(() => _filter = QueueFilter.values[i]),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _adminState,
                builder: (context, _) {
                  final loading = _adminState.isLoading && _adminState.pendingSubmissions.isEmpty;
                  final failed = _adminState.error != null && _adminState.pendingSubmissions.isEmpty;
                  return BffFadeSwitcher(
                    stateKey: loading
                        ? 'loading'
                        : failed
                            ? 'error'
                            : _adminState.filtered(_filter).isEmpty
                                ? 'empty'
                                : 'list',
                    child: _queueBody(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _queueBody() {
    if (_adminState.isLoading && _adminState.pendingSubmissions.isEmpty) {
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

    if (_adminState.error != null && _adminState.pendingSubmissions.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load queue',
            message: _adminState.error!,
            buttonLabel: 'Retry',
            onButton: () => _adminState.load(force: true),
          ),
        ),
      );
    }

    final items = _adminState.filtered(_filter);

    if (items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _adminState.load(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 64),
            EmptyState(
              icon: Icons.check_circle_outline,
              title: 'No pending submissions',
              message: 'New submissions will appear here.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _adminState.load(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          0,
          AppSpacing.screenPadding,
          AppSpacing.xl,
        ),
        children: [
          BffGroup(
            children: [
              for (final item in items)
                _SubmissionRow(
                  submission: item,
                  onTap: () => _openSubmission(item),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubmissionRow extends StatelessWidget {
  const _SubmissionRow({
    required this.submission,
    required this.onTap,
  });

  final AdminSubmission submission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(submission.type.icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    submission.type.label,
                    style: AppText.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    submission.placeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'by ${submission.contributor} · ${submission.timeAgo}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
