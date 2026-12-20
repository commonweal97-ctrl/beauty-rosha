// lib/services/sentry_filter.dart
import 'package:sentry_flutter/sentry_flutter.dart';

/// Фильтр сетевого шума Flutter-клиента для Sentry.
///
/// Отсекает исключения, которые возникают при потере сети / переключении
/// Wi-Fi↔LTE / закрытии приложения: это НЕ серверные баги, и они не должны
/// засорять Telegram-алерты. Реальные ошибки (TypeError, StateError,
/// MissingPluginException и т.п.) возвращают false и улетают в Sentry.
bool isNetworkNoise(SentryEvent event) {
  final throwable = event.throwable;
  final text = '${throwable ?? ''} ${event.message?.formatted ?? ''}';

  // Сетевые ошибки Dart/Flutter (package:http, dart:io).
  const networkMarkers = <String>[
    'ClientException',
    'HandshakeException',
    'OSError',
    'SocketException',
    'Connection closed',
    'Connection terminated',
    'Bad file descriptor',
    'No address associated with hostname',
  ];

  for (final marker in networkMarkers) {
    if (text.contains(marker)) return true;
  }

  // Убрать после обновления shared_preferences
  // (баг Android-плагина).
  if (text.contains('NoSuchMethodError') &&
      text.contains('SharedPreferencesApiRegistrar')) {
    return true;
  }

  return false;
}
