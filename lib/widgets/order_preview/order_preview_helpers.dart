import 'dart:convert';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:material_ui/material_ui.dart';

const _logTag = 'OrderPreview';

/// Разбирает поле `delivery_data` заказа в Map.
Map<String, dynamic> parseOrderPreviewDeliveryData(Map<String, dynamic> order) {
  try {
    final d = order['delivery_data'];
    if (d is String) return jsonDecode(d) as Map<String, dynamic>;
    if (d is Map) return Map<String, dynamic>.from(d);
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'parseDeliveryData failed', e);
  }
  return {};
}

/// Иконка службы доставки по коду провайдера.
Widget orderPreviewProviderIcon(String provider) {
  final icons = {
    'CDEK': 'assets/images/CDEKLogo.png',
    'YANDEX': 'assets/images/YandexLogo.png',
    'FIVEPOST': 'assets/images/5postlogo.png',
    'RUSSIAN_POST': 'assets/images/Pochalogo.png',
    'OZON': 'assets/images/OzonLogo.png',
  };
  final path = icons[provider.toUpperCase()];
  if (path == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Image.asset(path, width: 18, height: 18, fit: BoxFit.contain),
  );
}

/// Форматирует дату заказа в вид «12 мая».
String formatOrderPreviewDate(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'мая',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    return '${date.day} ${months[date.month - 1]}';
  } on Exception catch (_) {
    return dateStr;
  }
}

/// Форматирует время заказа в вид «ЧЧ:ММ».
String formatOrderPreviewTime(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  } on Exception catch (_) {
    return '';
  }
}
