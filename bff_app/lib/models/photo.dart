import '../utils/json_utils.dart';

class Photo {
  final String id;
  final String? establishmentId;
  final String? mealId;
  final String uploadedBy;
  final String storagePath;
  final String caption;
  final int sortOrder;
  final DateTime createdAt;

  /// Resolved by PhotoService (public bucket URL). Empty if not resolved.
  final String url;

  const Photo({
    required this.id,
    this.establishmentId,
    this.mealId,
    required this.uploadedBy,
    required this.storagePath,
    this.caption = '',
    this.sortOrder = 0,
    required this.createdAt,
    this.url = '',
  });

  factory Photo.fromJson(Map<String, dynamic> json, {String url = ''}) => Photo(
        id: json['id'] as String,
        establishmentId: json['establishment_id'] as String?,
        mealId: json['meal_id'] as String?,
        uploadedBy: json['uploaded_by'] as String,
        storagePath: json['storage_path'] as String,
        caption: (json['caption'] as String?) ?? '',
        sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
        createdAt: parseDate(json['created_at']),
        url: url,
      );

  Photo copyWith({String? caption, int? sortOrder}) => Photo(
        id: id,
        establishmentId: establishmentId,
        mealId: mealId,
        uploadedBy: uploadedBy,
        storagePath: storagePath,
        caption: caption ?? this.caption,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        url: url,
      );
}