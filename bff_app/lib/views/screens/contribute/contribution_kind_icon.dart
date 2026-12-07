import 'package:flutter/material.dart';

import 'package:bff_app/models/contribution.dart';

/// Icon for each [ContributionKind], kept in the view layer so the model has
/// no Flutter widget dependency.
extension ContributionKindIcon on ContributionKind {
  IconData get icon => switch (this) {
        ContributionKind.priceChange => Icons.sell_outlined,
        ContributionKind.menuUpdate => Icons.format_list_bulleted,
        ContributionKind.newListing => Icons.add,
        ContributionKind.businessInfo => Icons.info_outline,
      };
}
