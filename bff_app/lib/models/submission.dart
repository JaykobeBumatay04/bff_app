import '../utils/enums.dart';
import '../utils/json_utils.dart';

class SubmissionDiffRow {
  final String label;
  final String current;
  final String submitted;
  final bool changed;

  const SubmissionDiffRow({
    required this.label,
    this.current = '',
    this.submitted = '',
    this.changed = false,
  });

  factory SubmissionDiffRow.fromJson(Map<String, dynamic> json) =>
      SubmissionDiffRow(
        label: (json['label'] as String?) ?? '',
        current: (json['current'] ?? '').toString(),
        submitted: (json['submitted'] ?? '').toString(),
        changed: (json['changed'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'label': label,
        'current': current,
        'submitted': submitted,
        'changed': changed,
      };
}

class Submission {
  final String id;
  final String? placeId;
  final String placeName;
  final String submittedBy;
  final SubmissionType type;
  final SubmissionStatus status;
  final List<SubmissionDiffRow> payload;
  final String? photoPath;
  final String? adminNote;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  const Submission({
    required this.id,
    this.placeId,
    required this.placeName,
    required this.submittedBy,
    required this.type,
    required this.status,
    this.payload = const [],
    this.photoPath,
    this.adminNote,
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
        id: json['id'] as String,
        placeId: json['establishment_id'] as String?,
        placeName: json['place_name'] as String,
        submittedBy: json['submitted_by'] as String,
        type: SubmissionType.fromDb(json['type'] as String),
        status: SubmissionStatus.fromDb(json['status'] as String),
        payload: ((json['payload'] as List?) ?? const [])
            .map((e) => SubmissionDiffRow.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        photoPath: json['photo_path'] as String?,
        adminNote: json['admin_note'] as String?,
        reviewedBy: json['reviewed_by'] as String?,
        reviewedAt: parseDateOrNull(json['reviewed_at']),
        createdAt: parseDate(json['created_at']),
      );
}
