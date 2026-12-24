import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Сервис для работы с заказами (preview и отмена).
class OrdersApi {
  /// Preview отмены заказа — возвращает CancellationInfo.
  static Future<Result<CancellationInfo>> cancelPreview(int orderId) async {
    // FIX: cancel-preview — GET (бэкенд #[Route('GET')]), не POST.
    // order_id — в query (?order_id=X), бэкенд читает $_GET['order_id'].
    final result = await ApiService.get(
      '/api/orders/cancel-preview?order_id=$orderId',
    );

    if (result.isFailure) {
      return Result.failure(
        result.errorOrNull ?? const ServerError('Ошибка сети'),
      );
    }

    final response = result.valueOrNull;
    if (response == null || response['success'] != true) {
      return Result.failure(
        ServerError(
          response?['message']?.toString() ??
              'Не удалось получить preview отмены',
        ),
      );
    }

    final data = response['data'];
    if (data is! Map) {
      return const Result.failure(ParseError('Некорректный ответ сервера'));
    }

    try {
      return Result.success(
        CancellationInfo.fromJson(Map<String, dynamic>.from(data)),
      );
    } on Object catch (e, st) {
      return Result.failure(
        UnknownError('Ошибка парсинга', cause: e, stackTrace: st),
      );
    }
  }

  /// Отменить заказ.
  static Future<Result<void>> cancel(int orderId) async {
    final result = await ApiService.post('/api/orders/cancel', {
      'order_id': orderId,
    });

    if (result.isFailure) {
      return Result.failure(
        result.errorOrNull ?? const ServerError('Ошибка сети'),
      );
    }

    final response = result.valueOrNull;
    if (response == null || response['success'] != true) {
      return Result.failure(
        ServerError(
          response?['message']?.toString() ?? 'Не удалось отменить заказ',
        ),
      );
    }

    return const Result.success(null);
  }

  /// Детали заказа: data — список (первый = заказ, остальные = позиции).
  static Future<Result<List<Map<String, dynamic>>>> detail(int orderId) async {
    final result = await ApiService.get('/api/orders/detail?order_id=$orderId');

    if (result.isFailure) {
      return Result.failure(
        result.errorOrNull ?? const ServerError('Ошибка сети'),
      );
    }

    final response = result.valueOrNull;
    if (response == null) {
      return const Result.failure(ParseError('Пустой ответ сервера'));
    }

    final rawData = response['data'];
    // §2.9: data — List (первый = заказ). Старый формат: Map {items: [...]}.
    List<Map<String, dynamic>>? data;
    if (rawData is List) {
      data = asList<Map<String, dynamic>>(rawData);
    } else if (rawData is Map) {
      data = asList<Map<String, dynamic>>(rawData['items']);
    }
    if (data == null || data.isEmpty) {
      return const Result.failure(ParseError('Заказ не найден'));
    }

    return Result.success(data);
  }

  /// Трекинг заказа (история статусов + URL).
  static Future<Result<Map<String, dynamic>>> track(int orderId) async {
    final result = await ApiService.get(
      '/api/orders/track',
      queryParams: {'order_id': '$orderId'},
    );

    if (result.isFailure) {
      return Result.failure(
        result.errorOrNull ?? const ServerError('Ошибка сети'),
      );
    }

    final response = result.valueOrNull;
    if (response == null) {
      return const Result.failure(ParseError('Пустой ответ сервера'));
    }

    return Result.success(Map<String, dynamic>.from(response));
  }

  /// Сменить способ оплаты заказа (владелец).
  static Future<Result<void>> setPaymentMethod(
    int orderId,
    String method,
  ) async {
    final result = await ApiService.post('/api/orders/payment-method', {
      'order_id': orderId,
      'payment_method': method,
    });

    if (result.isFailure) {
      return Result.failure(
        result.errorOrNull ?? const ServerError('Ошибка сети'),
      );
    }

    final response = result.valueOrNull;
    if (response == null || response['success'] != true) {
      return Result.failure(
        ServerError(
          response?['message']?.toString() ??
              'Не удалось сменить способ оплаты',
        ),
      );
    }

    return const Result.success(null);
  }
}
