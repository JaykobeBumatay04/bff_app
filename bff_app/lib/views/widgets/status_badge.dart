import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/models/submission_status.dart';

export 'package:bff_app/models/submission_status.dart';

/// Colored status pill used in My submissions and the admin screens.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final SubmissionStatus status;

  String get label {
    switch (status) {
      case SubmissionStatus.pending:
        return 'Pending';
      case SubmissionStatus.approved:
        return 'Approved';
      case SubmissionStatus.changesRequested:
        return 'Changes requested';
      case SubmissionStatus.rejected:
        return 'Rejected';
    }
  }

  Color get color {
    switch (status) {
      case SubmissionStatus.pending:
        return AppColors.warning;
      case SubmissionStatus.approved:
        return AppColors.secondary;
      case SubmissionStatus.changesRequested:
        return AppColors.info;
      case SubmissionStatus.rejected:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppSpacing.radiusFull)),
      child: Text(label, style: AppText.caption.copyWith(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}
