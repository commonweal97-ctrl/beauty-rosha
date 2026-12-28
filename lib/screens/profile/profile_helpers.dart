// lib/screens/profile/profile_helpers.dart
import 'dart:async';

import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

const _logTag = 'ProfileScreen';

/// Загружает данные профиля с повтором при сетевых ошибках.
Future<Result<Map<String, dynamic>>> profileGetWithRetry(
  String path, {
  int maxAttempts = 3,
  Map<String, dynamic>? queryParams,
}) async {
  Result<Map<String, dynamic>>? last;
  for (var i = 0; i < maxAttempts; i++) {
    final result = await ApiService.get(
      path,
      forceRefresh: i > 0,
      queryParams: queryParams,
    );
    if (result.isSuccess) return result;
    last = result;

    final err = result.errorOrNull;
    if (err is BusinessError) return result;

    if (i < maxAttempts - 1) {
      await Future<void>.delayed(Duration(milliseconds: 500 * (i + 1)));
    }
  }
  return last ?? Result.failure(UnknownError('Exhausted retries for $path'));
}

/// Прогревает сессию и сбрасывает кэш профильных разделов.
Future<void> prepareProfileSession() async {
  try {
    await ApiService.loadCookies();
    ApiService.invalidateCache(prefix: '/api/orders/');
    ApiService.invalidateCache(prefix: '/api/profile/');
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'prepareSession failed', e);
  }
}

/// Безопасно вызывает загрузку провайдера, логируя ошибку.
Future<void> safeProfileProviderCall(Future<void> Function() call) async {
  try {
    await call();
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'provider call failed', e);
  }
}

/// Форматирует дату сгорания бонусов как «дд мес».
String formatProfileExpiryDate(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr).toLocal();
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

/// Склоняет «бренд добавлен» по количеству.
String pluralizeProfileBrands(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return 'бренд добавлен';
  if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
    return 'бренда добавлено';
  }
  return 'брендов добавлено';
}

/// Текст «N сгорят дата» по первой партии бонусов.
String profileExpiringText(List<Map<String, dynamic>> batches) {
  if (batches.isEmpty) return '';
  final amount = asInt(batches.first['amount']) ?? 0;
  final date = formatProfileExpiryDate(
    asString(batches.first['expires_at']) ?? '',
  );
  return '$amount сгорят $date';
}
