import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Отзывы пользователя: `/api/reviews/my` (P2-APIDUP).
class ReviewService {
  ReviewService._();

  /// Список товаров/отзывов пользователя (для оценки и истории).
  static Future<Result<Map<String, dynamic>>> getMyReviews() {
    return ApiService.get('/api/reviews/my', forceRefresh: true);
  }
}
