import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Рекомендации: `/api/recommendations/*` (P2-APIDUP).
///
/// Централизованная точка — endpoint'ы не хардкодятся в экранах/провайдерах.
class RecommendationService {
  RecommendationService._();

  /// Персональные рекомендации пользователя (главная/профиль/корзина).
  ///
  /// [type] — `home` | `profile` | `cart` (опционально).
  static Future<Result<Map<String, dynamic>>> getUserRecommendations({
    int page = 1,
    int limit = 24,
    String? type,
  }) {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (type != null && type.isNotEmpty) params['type'] = type;
    return ApiService.get('/api/recommendations/user', queryParams: params);
  }

  /// Похожие товары для карточки (по product_id).
  static Future<Result<Map<String, dynamic>>> getProductRecommendations(
    int productId, {
    int limit = 12,
  }) {
    return ApiService.get(
      '/api/recommendations/product',
      queryParams: {
        'product_id': productId.toString(),
        'limit': limit.toString(),
      },
    );
  }

  /// Популярные рекомендации (поиск/каталог).
  static Future<Result<Map<String, dynamic>>> getPopularRecommendations({
    int limit = 24,
  }) {
    return ApiService.get(
      '/api/recommendations/popular',
      queryParams: {'limit': limit.toString()},
    );
  }
}
