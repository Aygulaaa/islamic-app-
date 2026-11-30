/// Reads a JSON object leniently, so documents written by different people
/// and tools parse the same way:
///
/// - every field can go by several names (`text`, `body`, `line`, ...);
/// - names match regardless of case, `_`, `-` and spaces, so `start_scene`,
///   `startScene` and `Start Scene` are one field;
/// - values are coerced when close enough (`"5"` is a number, `"yes"` true,
///   a single value is a one-element list).
class JsonFields {
  final Map<String, Object?> _fields;

  JsonFields(Object? value) : _fields = _normalize(value);

  static Map<String, Object?> _normalize(Object? value) {
    if (value is! Map) return const {};
    return {
      for (final entry in value.entries) normalizeKey('${entry.key}'): entry.value,
    };
  }

  static String normalizeKey(String key) =>
      key.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');

  static bool isObject(Object? value) => value is Map;

  bool get isEmpty => _fields.isEmpty;

  /// True when one of [names] is present, even with a null value.
  bool has(List<String> names) =>
      names.any((name) => _fields.containsKey(normalizeKey(name)));

  /// The first non-null value among [names].
  Object? raw(List<String> names) {
    for (final name in names) {
      final value = _fields[normalizeKey(name)];
      if (value != null) return value;
    }
    return null;
  }

  String? string(List<String> names) => asString(raw(names));

  int? integer(List<String> names) => asNumber(raw(names))?.toInt();

  num? number(List<String> names) => asNumber(raw(names));

  bool? boolean(List<String> names) => asBool(raw(names));

  List<Object?> list(List<String> names) => asList(raw(names));

  JsonFields object(List<String> names) => JsonFields(raw(names));

  /// Entries of the object at [names], with their original keys.
  Map<String, Object?> entries(List<String> names) => asMap(raw(names));

  static String? asString(Object? value) {
    if (value == null || value is Map || value is List) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }

  static num? asNumber(Object? value) => switch (value) {
    final num n => n,
    final String s => num.tryParse(s.trim()),
    final bool b => b ? 1 : 0,
    _ => null,
  };

  static bool? asBool(Object? value) => switch (value) {
    final bool b => b,
    final num n => n != 0,
    final String s => switch (s.trim().toLowerCase()) {
      'true' || 'yes' || 'y' || '1' || 'on' => true,
      'false' || 'no' || 'n' || '0' || 'off' => false,
      _ => null,
    },
    _ => null,
  };

  static List<Object?> asList(Object? value) => switch (value) {
    null => const [],
    final List<Object?> list => list,
    _ => [value],
  };

  static Map<String, Object?> asMap(Object? value) => value is Map
      ? {for (final entry in value.entries) '${entry.key}': entry.value}
      : const {};
}
