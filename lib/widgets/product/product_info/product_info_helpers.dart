import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/models/product_detail.dart';

/// Возвращает абсолютный URL изображения из отзыва.
String productInfoImageUrl(String url) {
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

/// Возвращает текст-превью отзыва (текст, достоинства или недостатки).
String reviewPreviewText(ProductReview review) {
  if (review.text != null && review.text!.trim().isNotEmpty) {
    return review.text!.trim();
  }
  if (review.pros != null && review.pros!.trim().isNotEmpty) {
    return 'Достоинства: ${review.pros!.trim()}';
  }
  if (review.cons != null && review.cons!.trim().isNotEmpty) {
    return 'Недостатки: ${review.cons!.trim()}';
  }
  return '';
}

/// Короткая версия HTML-описания (без тегов, до 120 символов).
String? shortHtmlDescription(String? html) {
  if (html == null) return null;
  final text = html.replaceAll(RegExp('<[^>]+>'), '');
  final cut = text.length > 120 ? text.substring(0, 120) : text;
  return '$cut...';
}

/// Склонение слова «оценка» для количества отзывов.
String pluralProductReviews(int count) {
  final mod10 = count % 10;
  final mod100 = count % 100;
  if (mod10 == 1 && mod100 != 11) return 'оценка';
  if ([2, 3, 4].contains(mod10) && ![12, 13, 14].contains(mod100)) {
    return 'оценки';
  }
  return 'оценок';
}

/// Склонение слова «вопрос» для количества вопросов.
String pluralProductQuestions(int count) {
  final mod10 = count % 10;
  final mod100 = count % 100;
  if (mod10 == 1 && mod100 != 11) return 'вопрос';
  if ([2, 3, 4].contains(mod10) && ![12, 13, 14].contains(mod100)) {
    return 'вопроса';
  }
  return 'вопросов';
}
