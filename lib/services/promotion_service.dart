// lib/services/promotion_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Промо-акции (2+1, скидки — деньги).
class PromotionService {
  static const _logTag = 'PromotionService';

  /// Кэш промо.
  static List<Map<String, dynamic>>? cachedPromotions;

  /// Загружает активные акции с сервера.
  /// При ошибке — возвращает кэш или пустой список.
  static Future<List<Map<String, dynamic>>> fetchActivePromotions() async {
    final result = await ApiService.get('/api/promotions/active-list');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'fetchActivePromotions failed: ${result.errorOrNull?.message}',
      );
      return cachedPromotions ?? [];
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return cachedPromotions ?? [];

    final list = data['promotions'];
    if (list is! List) return cachedPromotions ?? [];

    cachedPromotions = list.whereType<Map<String, dynamic>>().toList();

    return cachedPromotions!;
  }

  /// Рассчитывает акции локально.
}
