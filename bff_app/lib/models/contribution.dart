import 'package:bff_app/models/submission_status.dart';

/// Matches JD's `submissions.type` column values so Admin Review parses them cleanly.
enum ContributionKind {
  priceChange,
  menuUpdate,
  newListing,
  businessInfo;

  String get dbValue => switch (this) {
        ContributionKind.priceChange => 'price_change',
        ContributionKind.menuUpdate => 'menu_update',
        ContributionKind.newListing => 'new_listing',
        ContributionKind.businessInfo => 'business_info',
      };

  static ContributionKind fromDb(String? value) => switch (value) {
        'price_change' => ContributionKind.priceChange,
        'menu_update' => ContributionKind.menuUpdate,
        'new_listing' => ContributionKind.newListing,
        'business_info' => ContributionKind.businessInfo,
        _ => ContributionKind.newListing,
      };

  String get label => switch (this) {
        ContributionKind.priceChange => 'Price change',
        ContributionKind.menuUpdate => 'Menu update',
        ContributionKind.newListing => 'New listing',
        ContributionKind.businessInfo => 'Business info',
      };

  String get sectionTitle => switch (this) {
        ContributionKind.newListing => 'Submitted details',
        _ => 'Submitted vs. current',
      };

  String get primaryColumnTitle => switch (this) {
        ContributionKind.priceChange || ContributionKind.menuUpdate => 'Meal',
        ContributionKind.newListing || ContributionKind.businessInfo => 'Field',
      };
}

class EstablishmentOption {
  const EstablishmentOption({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.hours,
    required this.contact,
    required this.priceRange,
    this.meals = const [],
  });

  final String id;
  final String name;
  final String type;
  final String address;
  final String hours;
  final String contact;
  final String priceRange;
  final List<MealOption> meals;
}

class MealOption {
  const MealOption({
    this.id,
    required this.name,
    required this.price,
  });

  final String? id;
  final String name;
  final double price;

  String get formattedPrice =>
      price % 1 == 0 ? '₱${price.toInt()}' : '₱${price.toStringAsFixed(2)}';
}

/// One row in `submissions.payload` JSON array, matching JD's `SubmissionDiffRow`.
class ContributionPayloadRow {
  const ContributionPayloadRow({
    required this.label,
    this.currentValue,
    required this.submittedValue,
    this.changed = true,
    this.dishes,
  });

  factory ContributionPayloadRow.fromJson(Map<String, dynamic> json) {
    final rawDishes = json['dishes'];
    return ContributionPayloadRow(
      label: json['label']?.toString() ?? '',
      currentValue: json['current']?.toString(),
      submittedValue: json['submitted']?.toString() ?? '',
      changed: json['changed'] == true,
      dishes: rawDishes is List
          ? [
              for (final d in rawDishes)
                if (d is Map) DishEntry.fromJson(Map<String, dynamic>.from(d)),
            ]
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        if (currentValue != null) 'current': currentValue,
        'submitted': submittedValue,
        'changed': changed,
        if (dishes != null) 'dishes': [for (final d in dishes!) d.toJson()],
      };

  final String label;
  final String? currentValue;
  final String submittedValue;
  final bool changed;

  /// Only on the new-listing "Dishes" row: structured name + price list.
  final List<DishEntry>? dishes;
}

/// One dish in a new listing's "Dishes" row: `{"name": "...", "price": 65}`.
class DishEntry {
  const DishEntry({required this.name, required this.price});

  factory DishEntry.fromJson(Map<String, dynamic> json) {
    final raw = json['price'];
    return DishEntry(
      name: json['name']?.toString() ?? '',
      price: raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '') ?? 0,
    );
  }

  final String name;
  final double price;

  /// Whole prices go out as integers (65), others as decimals (65.5).
  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price % 1 == 0 ? price.toInt() : price,
      };

  /// "65" or "65.50", for the price field.
  String get priceText => price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);

  /// "Adobo + Rice - ₱65", the existing best-selling meal format.
  String get label => '$name - ₱$priceText';

  /// "Adobo + Rice – ₱65", for showing on screen.
  String get displayLabel => '$name – ₱$priceText';
}

/// Display-only helpers for payload rows (Review, Submission detail).
/// The payload itself is never changed.
extension ContributionRowsDisplay on List<ContributionPayloadRow> {
  /// Drops "Sample dish" when there is also a "Dishes" row: it only repeats
  /// the first dish (kept in the payload for older readers).
  List<ContributionPayloadRow> withoutDuplicateSampleDish() {
    final hasDishes = any((r) => r.label.trim().toLowerCase() == 'dishes');
    if (!hasDishes) return this;
    return where((r) => r.label.trim().toLowerCase() != 'sample dish').toList();
  }
}

extension ContributionRowDisplay on ContributionPayloadRow {
  /// "Dishes" shows one dish per line, from the structured list when present,
  /// else from the "a; b" text. Other rows show their submitted value.
  String get displayValue {
    if (label.trim().toLowerCase() != 'dishes') return submittedValue;
    final list = dishes;
    if (list != null && list.isNotEmpty) {
      return list.map((d) => d.displayLabel).join('\n');
    }
    return submittedValue
        .split(';')
        .map((s) => s.trim().replaceFirst(' - ₱', ' – ₱'))
        .where((s) => s.isNotEmpty)
        .join('\n');
  }
}

/// Draft passed from KE-04/05/06/07 into KE-09 Review before submit.
class ContributionDraft {
  const ContributionDraft({
    required this.kind,
    required this.placeName,
    required this.rows,
    this.establishmentId,
    this.resubmitSubmissionId,
  });

  final ContributionKind kind;
  final String placeName;
  final List<ContributionPayloadRow> rows;
  final String? establishmentId;

  /// Non-null when editing and resubmitting a `changes_requested` entry (KE-12).
  final String? resubmitSubmissionId;

  bool get hasCurrentColumn => rows.any((r) => r.currentValue != null);
}

/// A submission owned by the currently signed-in user (KE-11 to KE-14).
class UserSubmission {
  const UserSubmission({
    required this.id,
    required this.kind,
    required this.status,
    required this.placeName,
    required this.timeAgo,
    required this.rows,
    this.establishmentId,
    this.adminNote,
  });

  factory UserSubmission.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    final rows = <ContributionPayloadRow>[
      if (rawPayload is List)
        for (final item in rawPayload)
          if (item is Map<String, dynamic>)
            ContributionPayloadRow.fromJson(item)
          else if (item is Map)
            ContributionPayloadRow.fromJson(Map<String, dynamic>.from(item)),
    ];

    final createdAt =
        DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal();

    return UserSubmission(
      id: json['id']?.toString() ?? '',
      establishmentId: json['establishment_id']?.toString(),
      kind: ContributionKind.fromDb(json['type'] as String?),
      status: _parseStatus(json['status'] as String?),
      placeName: (json['place_name'] as String?)?.trim().isNotEmpty == true
          ? (json['place_name'] as String).trim()
          : 'Unnamed place',
      timeAgo: _formatTimeAgo(createdAt),
      adminNote: (json['admin_note'] as String?)?.trim(),
      rows: rows,
    );
  }

  final String id;
  final String? establishmentId;
  final ContributionKind kind;
  final SubmissionStatus status;
  final String placeName;
  final String timeAgo;
  final String? adminNote;
  final List<ContributionPayloadRow> rows;

  bool get hasCurrentColumn => rows.any((r) => r.currentValue != null);

  static SubmissionStatus _parseStatus(String? raw) => switch (raw) {
        'approved' => SubmissionStatus.approved,
        'changes_requested' => SubmissionStatus.changesRequested,
        'rejected' => SubmissionStatus.rejected,
        _ => SubmissionStatus.pending,
      };

  static String _formatTimeAgo(DateTime? timestamp) {
    if (timestamp == null) return 'Recently';
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
