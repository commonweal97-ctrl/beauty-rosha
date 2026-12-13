import 'dart:io';
import 'package:flutter/services.dart';

/// Live Activity iOS (заказ в статус-баре).
class LiveActivityBridge {
  static const MethodChannel _channel = MethodChannel(
    'beautyrosha/live_activity',
  );
  static bool _loggingInitialized = false;

  /// Инициализация логирования ActivityKit.
  static void initLogging() {
    if (_loggingInitialized) return;
    _loggingInitialized = true;
    _channel.setMethodCallHandler((call) async {
      return null;
    });
  }

  /// Синхронизирует статус заказа в Live Activity.
  static Future<bool> syncOrderActivity(Map<String, dynamic> state) async {
    initLogging();
    if (!Platform.isIOS) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startOrUpdate', state);
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Завершает Live Activity заказа.
  static Future<bool> stopOrderActivity(int orderId) async {
    initLogging();
    if (!Platform.isIOS) return false;
    try {
      final res = await _channel.invokeMethod<bool>('endActivity', {
        'order_id': orderId,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }
}
