// lib/services/ssl_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:flutter/services.dart';

/// Доверие SSL-сертификатам (dev/staging).
class SslService {
  static const _logTag = 'SslService';

  static const MethodChannel _channel = MethodChannel('beautyrosha/ssl');

  /// Включает доверие всем сертификатам (только для dev).
  static Future<bool> trustAllCertificates() async {
    try {
      final result = await _channel.invokeMethod('trustAllCertificates');
      return result == true;
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'trustAllCertificates failed', e);
      return false;
    }
  }
}
