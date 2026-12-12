// lib/core/order_contract.dart
//
// Контракт ответа POST /api/orders/create (FLUTTER.md 2.1, правило 92).
// order_id должен быть в КОРНЕ ответа. Вложенный data.order_id также
// поддерживается (приоритетнее), для совместимости со старым API.
//
// Единая точка парсинга: checkout_button, cart_screen, product_detail_screen.

/// Достаёт order_id из ответа API. Приоритет: data.order_id -> order_id (корень).
/// Возвращает null, если поля нет или оно не парсится в int.
int? extractOrderId(Map<dynamic, dynamic>? response) {
  if (response == null) return null;
  final rawMap = response;
  final nested = rawMap['data'] is Map ? rawMap['data'] as Map : null;
  final raw = nested?['order_id'] ?? rawMap['order_id'];
  if (raw is int) return raw;
  return int.tryParse(raw?.toString() ?? '');
}

/// Достаёт total из ответа API. Приоритет: data.total -> total (корень).
double? extractTotal(Map<dynamic, dynamic>? response) {
  if (response == null) return null;
  final rawMap = response;
  final nested = rawMap['data'] is Map ? rawMap['data'] as Map : null;
  final raw = nested?['total'] ?? rawMap['total'];
  if (raw is num) return raw.toDouble();
  final parsed = double.tryParse(raw?.toString() ?? '');
  return parsed;
}
