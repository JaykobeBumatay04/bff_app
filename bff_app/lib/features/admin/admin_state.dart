import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_client.dart';
import '../search/search_service.dart';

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

  IconData get icon => switch (this) {
        SubmissionType.priceChange => Icons.sell_outlined,
        SubmissionType.menuUpdate => Icons.format_list_bulleted,
        SubmissionType.newListing => Icons.add,
        SubmissionType.businessInfo => Icons.info_outline,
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

/// Admin queue and dashboard state backed by Supabase when configured,
/// with local sample data kept as fallback for offline widget tests.
class AdminState extends ChangeNotifier {
  AdminState._();

  static final AdminState instance = AdminState._();

  int _approvedToday = isSupabaseInitialized ? 0 : 5;
  int _rejectedToday = isSupabaseInitialized ? 0 : 1;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  static List<AdminSubmission> _initialSubmissions() => [
    const AdminSubmission(
      id: 'sub-1',
      type: SubmissionType.priceChange,
      placeName: "Aling Nena's Karinderya",
      contributor: 'Ana S.',
      timeAgo: '10 min ago',
      sectionTitle: 'Submitted vs. current',
      primaryColumnTitle: 'Meal',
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
    ),
    const AdminSubmission(
      id: 'sub-2',
      type: SubmissionType.menuUpdate,
      placeName: "Kuya's Silogan",
      contributor: 'Mark R.',
      timeAgo: '1h ago',
      sectionTitle: 'Submitted vs. current',
      primaryColumnTitle: 'Meal',
      summaryNoun: 'menu items',
      rows: [
        SubmissionDiffRow(
          label: 'Tapsilog',
          currentValue: '₱85',
          submittedValue: '₱85',
          changed: false,
        ),
        SubmissionDiffRow(
          label: 'Longsilog',
          currentValue: '—',
          submittedValue: '₱75',
          changed: true,
        ),
        SubmissionDiffRow(
          label: 'Bangsilog',
          currentValue: '₱90',
          submittedValue: '₱95',
          changed: true,
        ),
      ],
    ),
    const AdminSubmission(
      id: 'sub-3',
      type: SubmissionType.newListing,
      placeName: 'Lutong Bahay ni Lola',
      contributor: 'Bea L.',
      timeAgo: '3h ago',
      sectionTitle: 'Submitted details',
      primaryColumnTitle: 'Field',
      rows: [
        SubmissionDiffRow(label: 'Name', submittedValue: 'Lutong Bahay ni Lola'),
        SubmissionDiffRow(label: 'Type', submittedValue: 'Karinderya'),
        SubmissionDiffRow(label: 'Location', submittedValue: 'P. Noval St., Sampaloc'),
        SubmissionDiffRow(label: 'Price range', submittedValue: '₱35–₱95'),
      ],
    ),
    const AdminSubmission(
      id: 'sub-4',
      type: SubmissionType.businessInfo,
      placeName: 'Tapa King Express',
      contributor: 'Jun P.',
      timeAgo: '1d ago',
      sectionTitle: 'Submitted vs. current',
      primaryColumnTitle: 'Field',
      summaryNoun: 'details',
      rows: [
        SubmissionDiffRow(
          label: 'Hours',
          currentValue: '8:00 AM – 8:00 PM',
          submittedValue: '7:00 AM – 9:00 PM',
          changed: true,
        ),
        SubmissionDiffRow(
          label: 'Contact',
          currentValue: '0917 123 4567',
          submittedValue: '0917 123 4567',
          changed: false,
        ),
        SubmissionDiffRow(
          label: 'Address',
          currentValue: 'España Blvd.',
          submittedValue: '1240 España Blvd.',
          changed: true,
        ),
      ],
    ),
  ];

  final List<AdminSubmission> _pending =
      isSupabaseInitialized ? <AdminSubmission>[] : _initialSubmissions();

  @visibleForTesting
  void resetForTest() {
    _approvedToday = 5;
    _rejectedToday = 1;
    _isLoading = false;
    _hasLoaded = false;
    _error = null;
    _pending
      ..clear()
      ..addAll(_initialSubmissions());
    notifyListeners();
  }

  List<AdminSubmission> get pendingSubmissions => List.unmodifiable(_pending);

  int get pendingCount => _pending.length;
  int get approvedToday => _approvedToday;
  int get rejectedToday => _rejectedToday;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<AdminSubmission> filtered(QueueFilter filter) {
    return _pending.where((s) => filter.matches(s.type)).toList();
  }

  /// Fetches pending submissions and today's review counts from Supabase.
  Future<void> load({bool force = false}) async {
    if (!isSupabaseInitialized) return;
    if (_isLoading || (_hasLoaded && !force)) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startOfDayUtc = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();

      final pendingRows = await supabase
          .from('submissions')
          .select(
            'id, establishment_id, place_name, submitted_by, type, status, payload, created_at, '
            'submitter:profiles!submitted_by(name)',
          )
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      final reviewedTodayRows = await supabase
          .from('submissions')
          .select('status')
          .inFilter('status', ['approved', 'rejected'])
          .gte('reviewed_at', startOfDayUtc);

      final loaded = <AdminSubmission>[
        for (final row in pendingRows)
          AdminSubmission.fromJson(Map<String, dynamic>.from(row)),
      ];

      var approvedCount = 0;
      var rejectedCount = 0;
      for (final row in reviewedTodayRows) {
        final status = row['status'] as String?;
        if (status == 'approved') approvedCount++;
        if (status == 'rejected') rejectedCount++;
      }

      _pending
        ..clear()
        ..addAll(loaded);
      _approvedToday = approvedCount;
      _rejectedToday = rejectedCount;
      _hasLoaded = true;
    } catch (e) {
      _error = 'Could not load submissions. Pull down to retry.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Approves a submission, publishes changes to establishments/meals,
  /// and notifies the contributor.
  Future<void> approve(String id) async {
    final submission = _findById(id);
    if (isSupabaseInitialized && submission != null) {
      final usedRpc = await _runWithRpcFallback(
        rpcName: 'approve_submission',
        rpcParams: {'p_submission_id': id},
        fallback: () => _approveDirect(submission),
      );
      if (usedRpc) {
        await _ensureApprovedCoordsSaved(submission);
        await _ensureApprovedDishesSaved(submission);
      }
      SearchService.instance.invalidateCatalogCache();
    }

    if (!_removeById(id)) return;
    _approvedToday++;
    notifyListeners();
  }

  /// Requests changes on a submission and notifies the contributor.
  Future<void> requestChanges(String id, String feedback) async {
    final submission = _findById(id);
    final note = feedback.trim();
    if (isSupabaseInitialized && submission != null) {
      await _runWithRpcFallback(
        rpcName: 'request_submission_changes',
        rpcParams: {'p_submission_id': id, 'p_note': note},
        fallback: () => _updateAndNotifyDirect(
          submission: submission,
          status: 'changes_requested',
          adminNote: note,
          notificationTitle: 'Changes requested',
          notificationMessage: '${submission.placeName} – $note',
        ),
      );
    }

    if (!_removeById(id)) return;
    notifyListeners();
  }

  /// Rejects a submission with a reason and notifies the contributor.
  Future<void> reject(String id, String reason) async {
    final submission = _findById(id);
    final note = reason.trim();
    if (isSupabaseInitialized && submission != null) {
      await _runWithRpcFallback(
        rpcName: 'reject_submission',
        rpcParams: {'p_submission_id': id, 'p_reason': note},
        fallback: () => _updateAndNotifyDirect(
          submission: submission,
          status: 'rejected',
          adminNote: note,
          notificationTitle: 'Submission rejected',
          notificationMessage: '${submission.placeName} – $note',
        ),
      );
    }

    if (!_removeById(id)) return;
    _rejectedToday++;
    notifyListeners();
  }

  Future<bool> _runWithRpcFallback({
    required String rpcName,
    required Map<String, dynamic> rpcParams,
    required Future<void> Function() fallback,
  }) async {
    try {
      await supabase.rpc(rpcName, params: rpcParams);
      return true;
    } on PostgrestException catch (e) {
      // PGRST202 = RPC not created in schema yet; fall back to direct table queries.
      if (e.code == 'PGRST202') {
        await fallback();
        return false;
      } else {
        rethrow;
      }
    }
  }

  /// Ensures `lat`/`lng` from [submission] are saved on the establishment even
  /// if a deployed `approve_submission` RPC in Supabase omitted coordinates.
  Future<void> _ensureApprovedCoordsSaved(AdminSubmission submission) async {
    final coords = _coordsForSubmission(submission);
    if (coords.isEmpty) return;

    var establishmentId = submission.establishmentId;
    if (establishmentId == null || establishmentId.isEmpty) {
      final subRow = await supabase
          .from('submissions')
          .select('establishment_id')
          .eq('id', submission.id)
          .maybeSingle();
      establishmentId = subRow?['establishment_id']?.toString();
    }
    if (establishmentId == null || establishmentId.isEmpty) return;

    final existing = await supabase
        .from('establishments')
        .select('lat, lng')
        .eq('id', establishmentId)
        .maybeSingle();
    if (existing == null) return;

    final existingLat = (existing['lat'] as num?)?.toDouble();
    final existingLng = (existing['lng'] as num?)?.toDouble();

    final needsLat = coords.containsKey('lat') &&
        (submission.type == SubmissionType.businessInfo
            ? existingLat != coords['lat']
            : existingLat == null);
    final needsLng = coords.containsKey('lng') &&
        (submission.type == SubmissionType.businessInfo
            ? existingLng != coords['lng']
            : existingLng == null);

    if (!needsLat && !needsLng) return;

    await supabase.from('establishments').update({
      if (needsLat) 'lat': coords['lat'],
      if (needsLng) 'lng': coords['lng'],
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', establishmentId);
  }

  static Map<String, dynamic> _coordsForSubmission(AdminSubmission submission) {
    return switch (submission.type) {
      SubmissionType.newListing =>
        _coordUpdates(_extractFieldMap(submission.rows, onlyChanged: false)),
      SubmissionType.businessInfo =>
        _coordUpdates(_extractFieldMap(submission.rows, onlyChanged: true)),
      _ => const <String, dynamic>{},
    };
  }

  /// Ensures dishes from [submission] are persisted in `meals` even if a
  /// deployed `approve_submission` RPC in Supabase omitted them or lacked
  /// `establishment_id`.
  Future<void> _ensureApprovedDishesSaved(AdminSubmission submission) async {
    if (submission.type == SubmissionType.newListing) {
      if (_extractDishes(submission.rows).isEmpty) return;
      final establishmentId = await _resolveEstablishmentId(submission);
      if (establishmentId == null) return;
      await _ensureNewListingMeals(establishmentId, submission.rows);
      return;
    }

    if (submission.type == SubmissionType.menuUpdate ||
        submission.type == SubmissionType.priceChange) {
      final establishmentId = await _resolveEstablishmentId(submission);
      if (establishmentId == null) return;
      await _upsertMenuMeals(establishmentId, submission.rows);
    }
  }

  Future<String?> _resolveEstablishmentId(AdminSubmission submission) async {
    final directId = _nonEmpty(submission.establishmentId);
    if (directId != null && !directId.startsWith('sample-')) return directId;

    final subRow = await supabase
        .from('submissions')
        .select('establishment_id')
        .eq('id', submission.id)
        .maybeSingle();
    final subEstId = _nonEmpty(subRow?['establishment_id']?.toString());
    if (subEstId != null) return subEstId;

    final placeName = submission.placeName.trim();
    if (placeName.isEmpty) return null;
    final byName = await supabase
        .from('establishments')
        .select('id')
        .ilike('name', placeName)
        .limit(1)
        .maybeSingle();
    return _nonEmpty(byName?['id']?.toString());
  }

  Future<void> _ensureNewListingMeals(
    String establishmentId,
    List<SubmissionDiffRow> rows,
  ) async {
    final dishes = _extractDishes(rows);
    if (dishes.isEmpty) return;

    final existingRows = await supabase
        .from('meals')
        .select('name')
        .eq('establishment_id', establishmentId);
    final existingNames = <String>{
      for (final r in existingRows)
        if ((r['name']?.toString() ?? '').trim().isNotEmpty)
          r['name'].toString().trim().toLowerCase(),
    };

    for (final dish in dishes) {
      if (!existingNames.add(dish.name.toLowerCase())) continue;
      await supabase.from('meals').insert({
        'establishment_id': establishmentId,
        'name': dish.name,
        'price': dish.price,
      });
    }
  }

  Future<void> _upsertMenuMeals(
    String establishmentId,
    List<SubmissionDiffRow> rows,
  ) async {
    for (final row in rows) {
      if (!row.changed) continue;
      final name = row.label.trim();
      final price = _parsePrice(row.submittedValue);
      if (price == null || name.isEmpty) continue;

      final existing = await supabase
          .from('meals')
          .select('id, price')
          .eq('establishment_id', establishmentId)
          .ilike('name', name)
          .maybeSingle();

      if (existing != null) {
        final currentPrice = (existing['price'] as num?)?.toDouble();
        if (currentPrice != price) {
          await supabase
              .from('meals')
              .update({
                'price': price,
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              })
              .eq('id', existing['id']);
        }
      } else {
        await supabase.from('meals').insert({
          'establishment_id': establishmentId,
          'name': name,
          'price': price,
        });
      }
    }
  }

  Future<void> _approveDirect(AdminSubmission submission) async {
    var establishmentId = _nonEmpty(submission.establishmentId);
    if (establishmentId != null && establishmentId.startsWith('sample-')) {
      establishmentId = null;
    }

    if (submission.type == SubmissionType.newListing) {
      final fields = _extractFieldMap(submission.rows, onlyChanged: false);
      final inserted = await supabase
          .from('establishments')
          .insert({
            'name': _nonEmpty(fields['name']) ?? submission.placeName,
            'type': _nonEmpty(fields['type']) ?? 'Karinderya',
            'address': fields['location'] ?? fields['address'] ?? '',
            'hours': fields['hours'] ?? '',
            'contact': fields['contact'] ?? '',
            'price_range': fields['price range'] ?? '',
            ..._coordUpdates(fields),
          })
          .select('id')
          .single();
      establishmentId = inserted['id']?.toString();

      if (establishmentId != null) {
        await _ensureNewListingMeals(establishmentId, submission.rows);
      }
    } else if (submission.type == SubmissionType.businessInfo) {
      establishmentId ??= await _resolveEstablishmentId(submission);
      if (establishmentId != null) {
        final fields = _extractFieldMap(submission.rows, onlyChanged: true);
        final updates = <String, dynamic>{
          if (_nonEmpty(fields['name']) != null) 'name': fields['name'],
          if (_nonEmpty(fields['type']) != null) 'type': fields['type'],
          if (_nonEmpty(fields['location'] ?? fields['address']) != null)
            'address': fields['location'] ?? fields['address'],
          if (_nonEmpty(fields['hours']) != null) 'hours': fields['hours'],
          if (_nonEmpty(fields['contact']) != null) 'contact': fields['contact'],
          if (_nonEmpty(fields['price range']) != null) 'price_range': fields['price range'],
          ..._coordUpdates(fields),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        if (updates.length > 1) {
          await supabase.from('establishments').update(updates).eq('id', establishmentId);
        }
      }
    } else if (submission.type == SubmissionType.priceChange ||
        submission.type == SubmissionType.menuUpdate) {
      establishmentId ??= await _resolveEstablishmentId(submission);
      if (establishmentId != null) {
        await _upsertMenuMeals(establishmentId, submission.rows);
      }
    }

    await _updateAndNotifyDirect(
      submission: submission,
      status: 'approved',
      establishmentId: establishmentId,
      notificationTitle: submission.type.approvedNotificationTitle,
      notificationMessage: submission.placeName,
    );
  }

  /// Parses a coordinate; returns null if missing, non-numeric, or out of range.
  static double? _parseCoord(String? raw, {required double min, required double max}) {
    final value = double.tryParse((raw ?? '').trim());
    if (value == null || value < min || value > max) return null;
    return value;
  }

  /// Builds `lat`/`lng` column entries from a submission field map.
  /// Payload labels are "Latitude"/"Longitude" (lowercased by [_extractFieldMap]);
  /// short forms and combined coordinate strings are accepted too.
  static Map<String, dynamic> _coordUpdates(Map<String, String> fields) {
    var lat = _parseCoord(
      fields['latitude'] ?? fields['lat'],
      min: -90,
      max: 90,
    );
    var lng = _parseCoord(
      fields['longitude'] ?? fields['lng'] ?? fields['lon'] ?? fields['long'],
      min: -180,
      max: 180,
    );
    if (lat == null || lng == null) {
      final combined =
          fields['coordinates'] ?? fields['coords'] ?? fields['map pin'] ?? fields['pin'];
      if (combined != null && combined.isNotEmpty) {
        final parts = combined.split(RegExp(r'[\s,;]+')).where((p) => p.isNotEmpty).toList();
        if (parts.length == 2) {
          lat ??= _parseCoord(parts[0], min: -90, max: 90);
          lng ??= _parseCoord(parts[1], min: -180, max: 180);
        }
      }
    }
    return {
      'lat': ?lat,
      'lng': ?lng,
    };
  }

  @visibleForTesting
  static Map<String, dynamic> extractCoordsForTest(
    List<SubmissionDiffRow> rows, {
    bool onlyChanged = false,
  }) {
    return _coordUpdates(_extractFieldMap(rows, onlyChanged: onlyChanged));
  }

  /// Extracts menu dishes from a new-listing submission's "Dishes" row,
  /// preferring structured `dishes` entries and falling back to `;`-separated text.
  static List<SubmissionDish> _extractDishes(List<SubmissionDiffRow> rows) {
    final result = <SubmissionDish>[];
    final seenNames = <String>{};

    void addIfValid(String name, double price) {
      final trimmed = name.trim();
      if (trimmed.isEmpty || price < 0) return;
      if (seenNames.add(trimmed.toLowerCase())) {
        result.add(SubmissionDish(name: trimmed, price: price));
      }
    }

    for (final row in rows) {
      if (row.label.trim().toLowerCase() != 'dishes') continue;
      if (row.dishes.isNotEmpty) {
        for (final dish in row.dishes) {
          addIfValid(dish.name, dish.price);
        }
      } else if (row.submittedValue.trim().isNotEmpty) {
        for (final part in row.submittedValue.split(';')) {
          final match = RegExp(
            r'^(.*)\s*[–-]\s*₱?\s*([0-9]+(?:\.[0-9]+)?)$',
          ).firstMatch(part.trim());
          if (match == null) continue;
          final price = double.tryParse(match.group(2)!);
          if (price != null) {
            addIfValid(match.group(1)!, price);
          }
        }
      }
    }

    return result;
  }

  @visibleForTesting
  static List<SubmissionDish> extractDishesForTest(List<SubmissionDiffRow> rows) {
    return _extractDishes(rows);
  }

  Future<void> _updateAndNotifyDirect({
    required AdminSubmission submission,
    required String status,
    String? adminNote,
    String? establishmentId,
    required String notificationTitle,
    required String notificationMessage,
  }) async {
    final reviewerId = supabase.auth.currentUser?.id;
    final updates = <String, dynamic>{
      'status': status,
      'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      'reviewed_by': ?reviewerId,
      'admin_note': ?adminNote,
      'establishment_id': ?establishmentId,
    };

    await supabase.from('submissions').update(updates).eq('id', submission.id);

    if (submission.submittedBy != null && submission.submittedBy!.isNotEmpty) {
      await supabase.from('notifications').insert({
        'user_id': submission.submittedBy,
        'submission_id': submission.id,
        'status': status,
        'title': notificationTitle,
        'message': notificationMessage,
      });
    }
  }

  static Map<String, String> _extractFieldMap(
    List<SubmissionDiffRow> rows, {
    required bool onlyChanged,
  }) {
    final map = <String, String>{};
    for (final row in rows) {
      if (onlyChanged && !row.changed) continue;
      map[row.label.trim().toLowerCase()] = row.submittedValue.trim();
    }
    return map;
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _parsePrice(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }

  AdminSubmission? _findById(String id) {
    for (final s in _pending) {
      if (s.id == id) return s;
    }
    return null;
  }

  bool _removeById(String id) {
    final index = _pending.indexWhere((s) => s.id == id);
    if (index == -1) return false;
    _pending.removeAt(index);
    return true;
  }
}