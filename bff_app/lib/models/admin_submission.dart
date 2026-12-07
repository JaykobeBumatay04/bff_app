/// Category of an admin-reviewable submission, matching the Review queue filter chips.
enum SubmissionType {
  priceChange,
  menuUpdate,
  newListing,
  businessInfo;

  String get dbValue => switch (this) {
        SubmissionType.priceChange => 'price_change',
        SubmissionType.menuUpdate => 'menu_update',
        SubmissionType.newListing => 'new_listing',
        SubmissionType.businessInfo => 'business_info',
      };

  static SubmissionType fromDb(String? value) => switch (value) {
        'price_change' => SubmissionType.priceChange,
        'menu_update' => SubmissionType.menuUpdate,
        'new_listing' => SubmissionType.newListing,
        'business_info' => SubmissionType.businessInfo,
        _ => SubmissionType.priceChange,
      };

  String get label => switch (this) {
        SubmissionType.priceChange => 'Price change',
        SubmissionType.menuUpdate => 'Menu update',
        SubmissionType.newListing => 'New listing',
        SubmissionType.businessInfo => 'Business info',
      };

  String get approvedNotificationTitle => switch (this) {
        SubmissionType.priceChange => 'Price change approved',
        SubmissionType.menuUpdate => 'Menu update approved',
        SubmissionType.newListing => 'Submission approved',
        SubmissionType.businessInfo => 'Business info approved',
      };

  String get sectionTitle => switch (this) {
        SubmissionType.newListing => 'Submitted details',
        _ => 'Submitted vs. current',
      };

  String get primaryColumnTitle => switch (this) {
        SubmissionType.priceChange || SubmissionType.menuUpdate => 'Meal',
        SubmissionType.newListing || SubmissionType.businessInfo => 'Field',
      };

  String get summaryNoun => switch (this) {
        SubmissionType.priceChange => 'prices',
        SubmissionType.menuUpdate => 'menu items',
        SubmissionType.businessInfo => 'details',
        SubmissionType.newListing => 'fields',
      };
}

/// Filter options on the Review queue screen.
enum QueueFilter {
  all,
  newListings,
  menu,
  prices,
  info;

  String get label => switch (this) {
        QueueFilter.all => 'All',
        QueueFilter.newListings => 'New listings',
        QueueFilter.menu => 'Menu',
        QueueFilter.prices => 'Prices',
        QueueFilter.info => 'Info',
      };

  bool matches(SubmissionType type) => switch (this) {
        QueueFilter.all => true,
        QueueFilter.newListings => type == SubmissionType.newListing,
        QueueFilter.menu => type == SubmissionType.menuUpdate,
        QueueFilter.prices => type == SubmissionType.priceChange,
        QueueFilter.info => type == SubmissionType.businessInfo,
      };
}

/// One dish entry in a new-listing submission's "Dishes" row.
class SubmissionDish {
  const SubmissionDish({required this.name, required this.price});

  static SubmissionDish? tryFromJson(Map<String, dynamic> json) {
    final name = (json['name']?.toString() ?? '').trim();
    final price = _parseNonNegativePrice(json['price']);
    if (name.isEmpty || price == null) return null;
    return SubmissionDish(name: name, price: price);
  }

  static double? _parseNonNegativePrice(dynamic raw) {
    if (raw is num) {
      final value = raw.toDouble();
      return value >= 0 ? value : null;
    }
    final text = raw?.toString().trim() ?? '';
    final match = RegExp(r'^₱?\s*([0-9]+(?:\.[0-9]+)?)$').firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }

  final String name;
  final double price;

  String get displayLabel {
    final priceText = price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
    return '$name – ₱$priceText';
  }
}

/// One row in the submission comparison or detail table.
class SubmissionDiffRow {
  const SubmissionDiffRow({
    required this.label,
    this.currentValue,
    required this.submittedValue,
    this.changed = false,
    this.dishes = const [],
  });

  factory SubmissionDiffRow.fromJson(Map<String, dynamic> json) {
    final rawDishes = json['dishes'];
    final parsedDishes = <SubmissionDish>[];
    if (rawDishes is List) {
      for (final item in rawDishes) {
        if (item is Map) {
          final dish = SubmissionDish.tryFromJson(Map<String, dynamic>.from(item));
          if (dish != null) parsedDishes.add(dish);
        }
      }
    }

    return SubmissionDiffRow(
      label: json['label']?.toString() ?? '',
      currentValue: json['current']?.toString(),
      submittedValue: json['submitted']?.toString() ?? '',
      changed: json['changed'] == true,
      dishes: List.unmodifiable(parsedDishes),
    );
  }

  final String label;
  final String? currentValue;
  final String submittedValue;
  final bool changed;
  final List<SubmissionDish> dishes;
}

/// A pending user submission awaiting admin review.
class AdminSubmission {
  const AdminSubmission({
    required this.id,
    required this.type,
    required this.placeName,
    required this.contributor,
    required this.timeAgo,
    required this.sectionTitle,
    required this.primaryColumnTitle,
    required this.rows,
    this.establishmentId,
    this.submittedBy,
    this.summaryNoun = 'items',
  });

  factory AdminSubmission.fromJson(Map<String, dynamic> json) {
    final type = SubmissionType.fromDb(json['type'] as String?);
    final rawPayload = json['payload'];
    final rows = <SubmissionDiffRow>[
      if (rawPayload is List)
        for (final item in rawPayload)
          if (item is Map<String, dynamic>)
            SubmissionDiffRow.fromJson(item)
          else if (item is Map)
            SubmissionDiffRow.fromJson(Map<String, dynamic>.from(item)),
    ];

    final submitter = json['submitter'];
    final submitterName = submitter is Map ? submitter['name'] as String? : null;
    final createdAt = DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal();

    return AdminSubmission(
      id: json['id']?.toString() ?? '',
      establishmentId: json['establishment_id']?.toString(),
      submittedBy: json['submitted_by']?.toString(),
      type: type,
      placeName: (json['place_name'] as String?)?.trim().isNotEmpty == true
          ? (json['place_name'] as String).trim()
          : 'Unnamed place',
      contributor: _formatContributor(submitterName),
      timeAgo: _formatTimeAgo(createdAt),
      sectionTitle: type.sectionTitle,
      primaryColumnTitle: type.primaryColumnTitle,
      summaryNoun: type.summaryNoun,
      rows: rows,
    );
  }

  final String id;
  final String? establishmentId;
  final String? submittedBy;
  final SubmissionType type;
  final String placeName;
  final String contributor;
  final String timeAgo;
  final String sectionTitle;
  final String primaryColumnTitle;
  final List<SubmissionDiffRow> rows;
  final String summaryNoun;

  bool get hasCurrentColumn => rows.any((r) => r.currentValue != null);

  String get summaryText {
    if (!hasCurrentColumn) return 'New establishment listing.';
    final changedCount = rows.where((r) => r.changed).length;
    return '$changedCount of ${rows.length} $summaryNoun changed.';
  }

  static String _formatContributor(String? fullName) {
    final trimmed = fullName?.trim() ?? '';
    if (trimmed.isEmpty) return 'Contributor';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first;
    return '${parts.first} ${parts.last[0].toUpperCase()}.';
  }

  static String _formatTimeAgo(DateTime? timestamp) {
    if (timestamp == null) return 'Recently';
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
