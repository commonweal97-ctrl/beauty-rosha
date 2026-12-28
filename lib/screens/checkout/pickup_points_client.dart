// lib/screens/checkout/pickup_points_client.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/pickup_parse.dart';
import 'package:beauty_rosha/core/pickup_urls.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/services/api_service.dart';

const _logTag = 'PickupMapScreen';

/// Исход запроса страницы ПВЗ.
enum PickupPointsOutcome {
  /// Страница загружена.
  success,

  /// Ошибка с текстом для пользователя.
  error,

  /// Нет данных ПВЗ в ответе.
  noData,

  /// Ошибка догрузки без текста.
  failure,
}

/// Результат загрузки страницы ПВЗ.
class PickupPointsResult {
  const PickupPointsResult._({
    required this.outcome,
    this.points = const [],
    this.total = 0,
    this.hasMore = false,
    this.error,
  });

  /// Успешная страница.
  factory PickupPointsResult.success({
    required List<PickupPoint> points,
    required int total,
    required bool hasMore,
  }) => PickupPointsResult._(
    outcome: PickupPointsOutcome.success,
    points: points,
    total: total,
    hasMore: hasMore,
  );

  /// Ошибка загрузки с текстом для пользователя.
  factory PickupPointsResult.error(String message) =>
      PickupPointsResult._(outcome: PickupPointsOutcome.error, error: message);

  /// Сервер вернул не-map data (список ПВЗ).
  factory PickupPointsResult.noData() =>
      const PickupPointsResult._(outcome: PickupPointsOutcome.noData);

  /// Ошибка без текста (догрузка списка).
  factory PickupPointsResult.failure() =>
      const PickupPointsResult._(outcome: PickupPointsOutcome.failure);

  /// Исход.
  final PickupPointsOutcome outcome;

  /// Точки страницы.
  final List<PickupPoint> points;

  /// Всего найдено.
  final int total;

  /// Есть ли следующая страница.
  final bool hasMore;

  /// Текст ошибки (для [PickupPointsOutcome.error]).
  final String? error;
}

/// Сетевые запросы списка ПВЗ (первая страница и догрузка).
class PickupPointsClient {
  /// Загружает первую страницу (с retry при Timeout).
  static Future<PickupPointsResult?> loadFirstPage({
    required String city,
    required String? region,
    required double cartTotal,
    required String search,
    required int limit,
    required bool Function() isMounted,
  }) async {
    try {
      final url = pickupPointsUrl(
        city: city,
        region: region,
        limit: limit,
        offset: 0,
        cartTotal: cartTotal,
        search: search,
      );

      // Retry: 1 попытка при Timeout
      var result = await ApiService.get(url);
      if (result.isFailure) {
        final err = result.errorOrNull?.message ?? '';
        if (err.toLowerCase().contains('timeout')) {
          AppLogger.warning(_logTag, 'loadPoints timeout, retry in 2s');
          await Future<void>.delayed(const Duration(seconds: 2));
          if (!isMounted()) return null;
          result = await ApiService.get(url);
        }
      }

      if (!isMounted()) return null;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadPoints failed: ${result.errorOrNull?.message}',
        );
        return PickupPointsResult.error('Ошибка загрузки');
      }

      final data = result.valueOrNull?['data'];
      if (data is! Map) {
        return PickupPointsResult.error('Нет доступных пунктов');
      }

      final points = parsePickupPoints(data['points'] as List?);
      final total = asInt(data['total']) ?? points.length;
      final hasMore = data['has_more'] == true;

      return PickupPointsResult.success(
        points: points,
        total: total,
        hasMore: hasMore,
      );
    } on Exception {
      return PickupPointsResult.error('Ошибка загрузки');
    }
  }

  /// Загружает следующую страницу.
  static Future<PickupPointsResult?> loadMore({
    required String city,
    required String? region,
    required double cartTotal,
    required String search,
    required int limit,
    required int offset,
    required int currentCount,
    required bool Function() isMounted,
  }) async {
    final url = pickupPointsUrl(
      city: city,
      region: region,
      limit: limit,
      offset: offset,
      cartTotal: cartTotal,
      search: search,
    );

    final result = await ApiService.get(url);
    if (!isMounted()) return null;

    if (result.isFailure) {
      return PickupPointsResult.failure();
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      return PickupPointsResult.noData();
    }

    final newPoints = parsePickupPoints(data['points'] as List?);
    final total =
        (data['total'] as num?)?.toInt() ?? (currentCount + newPoints.length);
    final hasMore = data['has_more'] == true;

    return PickupPointsResult.success(
      points: newPoints,
      total: total,
      hasMore: hasMore,
    );
  }
}
