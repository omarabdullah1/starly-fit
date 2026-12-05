/// Helpers for reading Postgres / JSONB payloads safely without Firebase types.
abstract class SbX {
  /// Picks a key from [map] checking [camel] first, then [snake] if provided.
  static dynamic pick(Map<String, dynamic> map, String camel, [String? snake]) {
    if (map.containsKey(camel)) return map[camel];
    if (snake != null && map.containsKey(snake)) return map[snake];
    return null;
  }

  /// Parses an ISO-8601 string, millis-since-epoch `num`, or `DateTime` to `DateTime?`.
  static DateTime? ts(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v)?.toLocal();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
    return null;
  }

  /// Serializes a `DateTime?` to UTC ISO-8601 string for Postgres / JSONB.
  static String? iso(DateTime? d) => d?.toUtc().toIso8601String();

  static String str(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
    String fallback = '',
  ]) {
    final v = pick(map, camel, snake);
    if (v == null) return fallback;
    final s = '$v';
    return s.isEmpty ? fallback : s;
  }

  static String? optStr(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final v = pick(map, camel, snake);
    if (v == null) return null;
    final s = '$v'.trim();
    return s.isEmpty ? null : s;
  }

  static int intVal(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
    int fallback = 0,
  ]) {
    final v = pick(map, camel, snake);
    return (v as num?)?.toInt() ?? fallback;
  }

  static int? optInt(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final v = pick(map, camel, snake);
    return (v as num?)?.toInt();
  }

  static double dbl(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
    double fallback = 0,
  ]) {
    final v = pick(map, camel, snake);
    return (v as num?)?.toDouble() ?? fallback;
  }

  static double? optDbl(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final v = pick(map, camel, snake);
    return (v as num?)?.toDouble();
  }

  static bool boolVal(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
    bool fallback = false,
  ]) {
    final v = pick(map, camel, snake);
    return v is bool ? v : fallback;
  }

  static List<String> strList(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final v = pick(map, camel, snake);
    if (v is Iterable) return v.map((e) => '$e').toList();
    return const [];
  }

  static List<int> intList(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
    List<int> fallback = const [],
  ]) {
    final v = pick(map, camel, snake);
    if (v is Iterable) {
      return v.map((e) => (e as num).toInt()).toList();
    }
    return fallback;
  }

  static Map<String, dynamic> jsonMap(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final v = pick(map, camel, snake);
    if (v is Map) return Map<String, dynamic>.from(v);
    return const {};
  }

  static Map<String, String> strMap(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final raw = jsonMap(map, camel, snake);
    return raw.map((k, v) => MapEntry(k, '$v'));
  }

  static Map<String, double> numMap(
    Map<String, dynamic> map,
    String camel, [
    String? snake,
  ]) {
    final raw = jsonMap(map, camel, snake);
    return raw.map((k, v) => MapEntry(k, (v as num).toDouble()));
  }

  /// Drops null values so Postgres updates don't overwrite defaults unnecessarily.
  static Map<String, dynamic> compact(Map<String, dynamic> raw) {
    return Map.fromEntries(raw.entries.where((e) => e.value != null));
  }
}
