import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/admin_controller.dart';
import 'package:bff_app/models/admin_submission.dart';

/// JD-03 Review submission, JD-04 Approve dialog, JD-05 Request changes sheet,
/// JD-06 Reject submission sheet.
class ReviewSubmissionScreen extends StatefulWidget {
  const ReviewSubmissionScreen({super.key});

  @override
  State<ReviewSubmissionScreen> createState() => _ReviewSubmissionScreenState();
}

class _ReviewSubmissionScreenState extends State<ReviewSubmissionScreen> {
  static const _fallbackSubmission = AdminSubmission(
    id: 'sub-fallback',
    type: SubmissionType.priceChange,
    placeName: "Aling Nena's Karinderya",
    contributor: 'Ana S.',
    timeAgo: '10 min ago',
    sectionTitle: 'Submitted vs. current',
    primaryColumnTitle: 'Dish',
    summaryNoun: 'prices',
    rows: [
      SubmissionDiffRow(
        label: 'Adobong Manok + Rice',
        currentValue: '₱65',
        submittedValue: '₱70',
        changed: true,
      ),
      SubmissionDiffRow(
        label: 'Sinigang na Baboy',
        currentValue: '₱75',
        submittedValue: '₱75',
        changed: false,
      ),
      SubmissionDiffRow(
        label: 'Tapsilog',
        currentValue: '₱85',
        submittedValue: '₱90',
        changed: true,
      ),
    ],
  );

  bool _submitting = false;

  AdminSubmission _resolveSubmission(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is AdminSubmission) return args;
    final pending = AdminState.instance.pendingSubmissions;
    return pending.isNotEmpty ? pending.first : _fallbackSubmission;
  }

  Future<void> _approve(AdminSubmission submission) async {
    if (_submitting) return;
    final confirmed = await showBffDialog(
      context,
      icon: Icons.check_circle_outline,
      iconColor: AppColors.secondary,
      iconBackground: AppColors.secondaryLight,
      title: 'Approve and publish?',
      message:
          'This ${submission.type.label.toLowerCase()} will go live for all users. The contributor will be notified.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Approve',
      confirmKind: BffButtonKind.primary,
    );
    if (confirmed != true || !mounted) return;

    await _performAction(
      () => AdminState.instance.approve(submission.id),
      'Approved and published. Contributor notified.',
    );
  }

  Future<void> _requestChanges(AdminSubmission submission) async {
    if (_submitting) return;
    final feedback = await showBffSheet<String>(
      context,
      title: 'Request changes',
      child: const _FeedbackSheetBody(
        inputLabel: 'What should the contributor fix?',
        inputHint: 'Please add prices for all dishes.',
        emptyError: 'Please tell the contributor what to fix.',
        submitLabel: 'Send request',
        submitKind: BffButtonKind.primary,
      ),
    );
    if (feedback == null || !mounted) return;

    await _performAction(
      () => AdminState.instance.requestChanges(submission.id, feedback),
      'Changes requested. Contributor notified.',
    );
  }

  Future<void> _reject(AdminSubmission submission) async {
    if (_submitting) return;
    final reason = await showBffSheet<String>(
      context,
      title: 'Reject submission',
      child: const _FeedbackSheetBody(
        inputLabel: 'Reason',
        inputHint: 'This establishment is outside the supported area near UST.',
        emptyError: 'Please enter a reason for rejecting this submission.',
        submitLabel: 'Reject',
        submitKind: BffButtonKind.danger,
      ),
    );
    if (reason == null || !mounted) return;

    await _performAction(
      () => AdminState.instance.reject(submission.id, reason),
      'Submission rejected. Contributor notified.',
    );
  }

  Future<void> _performAction(
    Future<void> Function() action,
    String successToast,
  ) async {
    setState(() => _submitting = true);
    try {
      await action();
      if (!mounted) return;
      _finish(successToast);
    } catch (e) {
      debugPrint('Admin action failed: $e');
      if (!mounted) return;
      setState(() => _submitting = false);
      showBffToast(
        context,
        'Could not save review action: $e',
        icon: Icons.error_outline,
      );
    }
  }

  void _finish(String toastMessage) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, toastMessage);
    } else {
      Navigator.pushReplacementNamed(context, Routes.reviewQueue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final submission = _resolveSubmission(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: BffAppBar(
          title: submission.type.label,
          showBack: true,
          onBack: () => Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushReplacementNamed(context, Routes.reviewQueue),
        ),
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
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          submission.placeName,
                          style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${submission.type.label} · by ${submission.contributor} · ${submission.timeAgo}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              submission.sectionTitle,
              style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ComparisonTable(submission: submission),
            const SizedBox(height: AppSpacing.sm),
            Text(submission.summaryText, style: AppText.caption),
            const SizedBox(height: AppSpacing.lg),
            BffButton(
              label: 'Approve',
              icon: Icons.check_circle_outline,
              onPressed: _submitting ? null : () => _approve(submission),
            ),
            const SizedBox(height: 10),
            BffButton(
              label: 'Request changes',
              icon: Icons.edit_outlined,
              kind: BffButtonKind.secondary,
              onPressed: _submitting ? null : () => _requestChanges(submission),
            ),
            const SizedBox(height: 10),
            BffButton(
              label: 'Reject',
              icon: Icons.close,
              kind: BffButtonKind.danger,
              onPressed: _submitting ? null : () => _reject(submission),
            ),
          ],
        ),
      ),
    );
  }
}

/// Display only (payload unchanged): new listings send "Sample dish" (the
/// first dish, for older readers) next to "Dishes", so hide the repeat.
List<SubmissionDiffRow> _visibleRows(List<SubmissionDiffRow> rows) {
  final hasDishes = rows.any((r) => r.label.trim().toLowerCase() == 'dishes');
  if (!hasDishes) return rows;
  return rows.where((r) => r.label.trim().toLowerCase() != 'sample dish').toList();
}

/// "Dishes" shows one dish per line, using structured dishes when present
/// or splitting the "a; b" submitted text otherwise.
String _displayValue(SubmissionDiffRow row) {
  if (row.label.trim().toLowerCase() != 'dishes') return row.submittedValue;
  if (row.dishes.isNotEmpty) {
    return row.dishes.map((d) => d.displayLabel).join('\n');
  }
  return row.submittedValue
      .split(';')
      .map((s) => s.trim().replaceFirst(' - ₱', ' – ₱'))
      .where((s) => s.isNotEmpty)
      .join('\n');
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({required this.submission});

  final AdminSubmission submission;

  @override
  Widget build(BuildContext context) {
    final hasCurrent = submission.hasCurrentColumn;
    final headerStyle = AppText.caption.copyWith(fontWeight: FontWeight.w600);
    final cellStyle = AppText.body.copyWith(fontSize: 13);

    return Container(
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
                  child: Text(submission.primaryColumnTitle, style: headerStyle),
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
          for (final row in _visibleRows(submission.rows)) ...[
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
                        row.currentValue ?? '',
                        style: cellStyle.copyWith(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: hasCurrent ? 2 : 5,
                    child: Text(
                      _displayValue(row),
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
    );
  }
}

class _FeedbackSheetBody extends StatefulWidget {
  const _FeedbackSheetBody({
    required this.inputLabel,
    required this.inputHint,
    required this.emptyError,
    required this.submitLabel,
    required this.submitKind,
  });

  final String inputLabel;
  final String inputHint;
  final String emptyError;
  final String submitLabel;
  final BffButtonKind submitKind;

  @override
  State<_FeedbackSheetBody> createState() => _FeedbackSheetBodyState();
}

class _FeedbackSheetBodyState extends State<_FeedbackSheetBody> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _errorText = widget.emptyError);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BffInput(
          label: widget.inputLabel,
          hint: widget.inputHint,
          controller: _controller,
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        BffButton(
          label: widget.submitLabel,
          kind: widget.submitKind,
          onPressed: _submit,
        ),
      ],
    );
  }
}
