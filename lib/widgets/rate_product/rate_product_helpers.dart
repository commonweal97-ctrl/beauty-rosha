import 'package:beauty_rosha/config/api_config.dart';

/// Возвращает абсолютный URL изображения товара для шторки оценки.
String rateProductImageUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

/// Парсит бонус из значения любого типа (или возвращает 0).
int parseRateProductBonus(dynamic bonus) {
  if (bonus == null) return 0;
  if (bonus is int) return bonus;
  if (bonus is String) return int.tryParse(bonus) ?? 0;
  return 0;
}

/// Форматирует подпись «Получен: ...» для карточки товара.
String rateProductReceivedText(dynamic dateRaw) {
  final date = (dateRaw ?? '').toString();
  if (date.length >= 10) return 'Получен: ${date.substring(0, 10)}';
  return 'Получен: Офлайн-покупка';
}
