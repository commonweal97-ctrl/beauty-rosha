// lib/screens/checkout/services/address_suggest_service.dart
// Правило 120: сервер (/api/address/suggest -> CourierZoneService) — единственный
// источник зоны. Клиент НЕ фильтрует по городу (сервер уже отфильтровал).
// Правило 100: единственная точка suggest для screen/sheet.
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/services/dadata_service.dart';

/// Debounce 500ms + cancel in-flight (rate-limit Dadata/HintData, правило 120).
class AddressSuggestService {
  /// Debounce перед вызовом Dadata (500ms): новый ввод отменяет предыдущий.
  static const Duration debounceMs = Duration(milliseconds: 500);

  static Timer? _debounce;
  static Completer<List<Map<String, dynamic>>>? _inflight;

  /// Подсказки адресов (без клиентского фильтра — сервер уже отфильтровал).
  /// Debounce 500ms: новый вызов отменяет предыдущий (cancel in-flight).
  static Future<List<Map<String, dynamic>>> suggest(String query) async {
    if (query.trim().length < 3) {
      _cancelInflight();
      return const <Map<String, dynamic>>[];
    }

    _cancelInflight();
    final completer = Completer<List<Map<String, dynamic>>>();
    _inflight = completer;

    _debounce?.cancel();
    _debounce = Timer(debounceMs, () async {
      try {
        final result = await DadataService.suggest(query);
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      } on Exception catch (e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      } finally {
        if (identical(_inflight, completer)) {
          _inflight = null;
        }
      }
    });

    return completer.future;
  }

  /// Отмена: закрывает in-flight, чтобы новый вызов не «ждал» старый.
  static void _cancelInflight() {
    final prev = _inflight;
    if (prev != null && !prev.isCompleted) {
      prev.complete(const <Map<String, dynamic>>[]);
    }
    _inflight = null;
    _debounce?.cancel();
    _debounce = null;
  }

  /// Для тестов: сброс.
  static void resetForTest() {
    _cancelInflight();
  }

  /// Для тестов: сериализация (проверка, что debounce работает).
  static String debugJson(List<Map<String, dynamic>> items) =>
      jsonEncode(items);
}
