/// Типобезопасные хелперы для парсинга JSON (`Map<String, dynamic>`).
///
/// Зачем: `json['id'] ?? 0` даёт `dynamic` → `argument_type_not_assignable`.
/// `json['id'] as int` — тоже (`dynamic`). Хелперы `asInt`/`asString`/...
/// принимают `Object?` и возвращают `T?` (или дефолт) — **без** `dynamic`.
library;

/// `Object?` → `int?` (null, если не `int`; `num` → `int`).
int? asInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim());
  return null;
}

/// `Object?` → `num?` (int/double/String-число, иначе null).
num? asNum(Object? v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v);
  return null;
}

/// `Object?` → `double?` (int/double/String-число, иначе null).
double? asDouble(Object? v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

/// `Object?` → `String?` (null, если не `String`; `num`/`bool` → `toString`).
String? asString(Object? v) {
  if (v is String) return v;
  if (v is num || v is bool) return v.toString();
  return null;
}

/// `Object?` → `bool?` (null, если не `bool`; `0`/`1` → `false`/`true`).
bool? asBool(Object? v) {
  if (v is bool) return v;
  if (v is int) return v != 0;
  return null;
}

/// `Object?` → `Map<String, dynamic>?` (null, если не `Map`).
Map<String, dynamic>? asMap(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return null;
}

/// `Object?` → `List<T>?` (null, если не `List`).
List<T>? asList<T>(Object? v) {
  if (v is List<T>) return v;
  if (v is List) return v.whereType<T>().toList();
  return null;
}
