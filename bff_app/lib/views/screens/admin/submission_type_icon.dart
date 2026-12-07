import 'package:flutter/material.dart';

import 'package:bff_app/models/admin_submission.dart';

/// Icon for each [SubmissionType], kept in the view layer so the model has no
/// Flutter widget dependency.
extension SubmissionTypeIcon on SubmissionType {
  IconData get icon => switch (this) {
        SubmissionType.priceChange => Icons.sell_outlined,
        SubmissionType.menuUpdate => Icons.format_list_bulleted,
        SubmissionType.newListing => Icons.add,
        SubmissionType.businessInfo => Icons.info_outline,
      };
}
