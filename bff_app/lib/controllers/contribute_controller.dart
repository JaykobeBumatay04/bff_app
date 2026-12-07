import 'package:flutter/foundation.dart';

import 'package:bff_app/models/contribution.dart';
import 'package:bff_app/models/submission_status.dart';
import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/services/submission_service.dart';

class ContributeState extends ChangeNotifier {
  ContributeState._();

  static final ContributeState instance = ContributeState._();

  final SubmissionService _service = SubmissionService.instance;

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

    if (!_service.isReady) {
      _establishments = _fallbackEstablishments();
      notifyListeners();
      return;
    }

    _loadingEstablishments = true;
    notifyListeners();

    try {
      final estRows = await _service.fetchEstablishments();

      final mealsByEst = <String, List<MealOption>>{};
      try {
        final mealRows = await _service.fetchMeals();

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

    if (!_service.isReady) {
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

    final userId = _service.currentUserId;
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
      final rows = await _service.fetchMySubmissions(userId);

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

    if (!_service.isReady) {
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

    final userId = _service.currentUserId;
    if (userId == null) {
      throw Exception('You must be logged in to submit a contribution.');
    }

    if (draft.resubmitSubmissionId != null) {
      await _service.resubmit(draft.resubmitSubmissionId!, {
        'place_name': draft.placeName,
        'payload': payloadJson,
        'status': 'pending',
        'admin_note': null,
        'reviewed_at': null,
        'reviewed_by': null,
      });
    } else {
      await _service.insertSubmission({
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
    if (!_service.isReady) return null;

    final userId = _service.currentUserId;
    if (userId == null) return null;

    try {
      final row = await _service.fetchMySubmission(id, userId);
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