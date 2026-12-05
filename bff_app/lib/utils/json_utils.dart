double parseDouble(dynamic v, [double fallback = 0.0]) =>
    v == null ? fallback : (v as num).toDouble();

double? parseDoubleOrNull(dynamic v) => v == null ? null : (v as num).toDouble();

DateTime parseDate(dynamic v) => DateTime.parse(v as String).toLocal();

DateTime? parseDateOrNull(dynamic v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();
