import 'package:cloud_firestore/cloud_firestore.dart';

/// Safe readers for loosely-typed Firestore maps.
abstract final class FsX {
  static DateTime? date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  static double? dbl(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int? integer(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static String str(dynamic v, [String fallback = '']) =>
      v is String ? v : (v?.toString() ?? fallback);

  static String? strOrNull(dynamic v) => v is String && v.isNotEmpty ? v : null;

  static bool boolean(dynamic v, [bool fallback = false]) => v is bool ? v : fallback;

  static List<String> strList(dynamic v) =>
      v is Iterable ? v.map((e) => e.toString()).toList() : const [];

  static List<int> intList(dynamic v) =>
      v is Iterable ? v.whereType<num>().map((e) => e.toInt()).toList() : const [];

  static Map<String, dynamic> map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : const {};

  static Timestamp? ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

  /// Drops null values so partial updates do not erase fields.
  static Map<String, dynamic> compact(Map<String, dynamic> m) =>
      Map.fromEntries(m.entries.where((e) => e.value != null));
}
