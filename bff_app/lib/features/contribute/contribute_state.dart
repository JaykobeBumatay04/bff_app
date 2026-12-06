import 'package:flutter/material.dart';

import '../../core/widgets/status_badge.dart' show SubmissionStatus;
import '../../data/sample_data.dart';
import '../../data/supabase_client.dart';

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

  IconData get icon => switch (this) {
        ContributionKind.priceChange => Icons.sell_outlined,
        ContributionKind.menuUpdate => Icons.format_list_bulleted,
        ContributionKind.newListing => Icons.add,
        ContributionKind.businessInfo => Icons.info_outline,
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

class ContributeState extends ChangeNotifier {
  ContributeState._();

  static final ContributeState instance = ContributeState._();

  List<EstablishmentOption> _establishments = [];
  List<UserSubmission> _mySubmissions = [];
  bool _loadingEstablishments = false;
  bool _loadingSubmissions = false;
  String? _submissionsError;

  List<EstablishmentOption> get establishments =>
      List.unmodifiable(_establishments);
  List<UserSubmission> get mySubmissions => List.unmodifiable(_mySubmissions);
  bool get loadingEstablishments => _loadingEstablishments;
  bool get loadingSubmissions => _loadingSubmissions;
  String? get submissionsError => _submissionsError;

  static List<EstablishmentOption> _fallbackEstablishments() => [
        EstablishmentOption(
          id: 'sample-1',
          name: "Aling Nena's Karinderya",
          type: 'Karinderya',
          address: 'P. Noval St., Sampaloc, Manila',
          hours: '7:00 AM – 8:00 PM',
          contact: '0917 000 1111',
          priceRange: '₱20–₱89',
          meals: const [
            MealOption(name: 'Adobong Manok + Rice', price: 65),
            MealOption(name: 'Sinigang na Baboy', price: 75),
            MealOption(name: 'Tapsilog', price: 85),
          ],
        ),
        EstablishmentOption(
          id: 'sample-2',
          name: "Kuya's Silogan",
          type: 'Food stall',
          address: 'Dapitan St., Sampaloc, Manila',
          hours: '6:00 AM – 10:00 PM',
          contact: '0918 222 3333',
          priceRange: '₱25–₱85',
          meals: const [
            MealOption(name: 'Tapsilog', price: 85),
            MealOption(name: 'Bangsilog', price: 90),
          ],
        ),
        EstablishmentOption(
          id: 'sample-3',
          name: 'Tapa King Express',
          type: 'Small restaurant',
          address: '1240 España Blvd., Sampaloc, Manila',
          hours: '7:00 AM – 9:00 PM',
          contact: '0917 123 4567',
          priceRange: '₱65–₱99',
          meals: const [
            MealOption(name: 'Tapa Classic', price: 95),
            MealOption(name: 'Tocino Meal', price: 85),
          ],
        ),
      ];

  Future<void> loadEstablishments({bool force = false}) async {
    if (_loadingEstablishments) return;

    if (!isSupabaseInitialized) {
      _establishments = _fallbackEstablishments();
      notifyListeners();
      return;
    }

    _loadingEstablishments = true;
    notifyListeners();

    try {
      final estRows = await supabase
          .from('establishments')
          .select('*')
          .order('name', ascending: true);

      final mealsByEst = <String, List<MealOption>>{};
      try {
        final mealRows = await supabase
            .from('meals')
            .select('id, establishment_id, name, price')
            .order('name', ascending: true);

        for (final m in mealRows) {
          final estId = m['establishment_id']?.toString();
          if (estId == null) continue;
          final priceNum = m['price'];
          final price = priceNum is num
              ? priceNum.toDouble()
              : double.tryParse(priceNum?.toString() ?? '') ?? 0;
          mealsByEst.putIfAbsent(estId, () => []).add(
                MealOption(
                  id: m['id']?.toString(),
                  name: (m['name'] as String?) ?? '',
                  price: price,
                ),
              );
        }
      } catch (e) {
        debugPrint('Meals load skipped: $e');
      }

      final loaded = <EstablishmentOption>[];
      for (final row in estRows) {
        final id = row['id']?.toString() ?? '';
        loaded.add(
          EstablishmentOption(
            id: id,
            name: (row['name'] as String?) ?? 'Unnamed place',
            type: (row['type'] as String?) ?? 'Karinderya',
            address: (row['address'] as String?) ??
                (row['location'] as String?) ??
                '',
            hours: (row['hours'] as String?) ?? '',
            contact: (row['contact'] as String?) ?? '',
            priceRange: (row['price_range'] as String?) ?? '',
            meals: mealsByEst[id] ?? const [],
          ),
        );
      }

      _establishments =
          loaded.isEmpty ? _fallbackEstablishments() : loaded;
    } catch (e) {
      debugPrint('Establishments load error: $e');
      if (_establishments.isEmpty) {
        _establishments = _fallbackEstablishments();
      }
    } finally {
      _loadingEstablishments = false;
      notifyListeners();
    }
  }

  Future<void> loadMySubmissions({bool force = false}) async {
    if (_loadingSubmissions) return;

    if (!isSupabaseInitialized) {
      if (_mySubmissions.isEmpty) {
        _mySubmissions = [
          const UserSubmission(
            id: 'local-1',
            kind: ContributionKind.priceChange,
            status: SubmissionStatus.changesRequested,
            placeName: "Kuya's Silogan",
            timeAgo: '1d ago',
            adminNote: 'Please add prices for all dishes.',
            rows: [
              ContributionPayloadRow(
                label: 'Tapsilog',
                currentValue: '₱85',
                submittedValue: '₱80',
                changed: true,
              ),
            ],
          ),
        ];
      }
      notifyListeners();
      return;
    }

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      _mySubmissions = [];
      _submissionsError = 'Please log in to view your submissions.';
      notifyListeners();
      return;
    }

    _loadingSubmissions = true;
    _submissionsError = null;
    notifyListeners();

    try {
      final rows = await supabase
          .from('submissions')
          .select(
            'id, establishment_id, place_name, type, status, payload, admin_note, created_at',
          )
          .eq('submitted_by', userId)
          .order('created_at', ascending: false);

      _mySubmissions = [
        for (final row in rows)
          UserSubmission.fromJson(Map<String, dynamic>.from(row)),
      ];
    } catch (_) {
      _submissionsError = 'Could not load your submissions. Pull down to retry.';
    } finally {
      _loadingSubmissions = false;
      notifyListeners();
    }
  }

  /// Inserts a new submission or updates an existing `changes_requested` submission back to `pending`.
  Future<void> submitDraft(ContributionDraft draft) async {
    final payloadJson = [for (final r in draft.rows) r.toJson()];

    if (!isSupabaseInitialized) {
      _mySubmissions.insert(
        0,
        UserSubmission(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          establishmentId: draft.establishmentId,
          kind: draft.kind,
          status: SubmissionStatus.pending,
          placeName: draft.placeName,
          timeAgo: 'Just now',
          rows: draft.rows,
        ),
      );
      notifyListeners();
      return;
    }

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('You must be logged in to submit a contribution.');
    }

    if (draft.resubmitSubmissionId != null) {
      await supabase.from('submissions').update({
        'place_name': draft.placeName,
        'payload': payloadJson,
        'status': 'pending',
        'admin_note': null,
        'reviewed_at': null,
        'reviewed_by': null,
      }).eq('id', draft.resubmitSubmissionId!);
    } else {
      await supabase.from('submissions').insert({
        'submitted_by': userId,
        if (draft.establishmentId != null &&
            !draft.establishmentId!.startsWith('sample-'))
          'establishment_id': draft.establishmentId,
        'place_name': draft.placeName,
        'type': draft.kind.dbValue,
        'status': 'pending',
        'payload': payloadJson,
      });
    }

    await loadMySubmissions(force: true);
  }

  /// One of the signed-in user's submissions by id, as My submissions shows
  /// it (cached list first, then Supabase). Null when it can't be found or
  /// loaded.
  Future<UserSubmission?> fetchSubmission(String id) async {
    for (final s in _mySubmissions) {
      if (s.id == id) return s;
    }
    if (!isSupabaseInitialized) return null;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;

    try {
      final row = await supabase
          .from('submissions')
          .select(
            'id, establishment_id, place_name, type, status, payload, admin_note, created_at',
          )
          .eq('id', id)
          .eq('submitted_by', userId)
          .maybeSingle();
      return row == null ? null : UserSubmission.fromJson(Map<String, dynamic>.from(row));
    } catch (e) {
      debugPrint('Submission load error: $e');
      return null;
    }
  }

  /// Helper to resolve an EstablishmentOption by ID when editing a submission.
  EstablishmentOption? findEstablishmentById(String? id) {
    if (id == null) return null;
    for (final e in _establishments) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Exposes sample categories from sample_data.dart so forms stay aligned.
  List<String> get categories => sampleCategories;
}