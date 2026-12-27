// lib/services/push_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/deep_link_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Push (FCM): инициализация, токен, обработка.
class PushService {
  /// Singleton.
  factory PushService() => _instance;
  PushService._();
  static const _logTag = 'PushService';

  static final PushService _instance = PushService._();

  FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  static bool _initialized = false;

  /// FCM-токен.
  String? get fcmToken => _fcmToken;

  /// Колбэк, который вызывается, когда пользователь тапнул по push.
  /// Устанавливается из `MainShell` → `_handleIncomingLink`.
  static void Function(String link)? onNotificationTap;

  /// Ссылка из push, ожидающая обработки (cold start / early hot start).
  static String? _pendingLink;

  /// Инициализация (FCM, локальные уведомления).
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _messaging = FirebaseMessaging.instance;

    await _messaging!.requestPermission();

    _messaging!.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;
      _saveTokenToServer(newToken);
    });

    try {
      _fcmToken = await _messaging!.getToken();
      if (_fcmToken != null) {
        unawaited(_saveTokenToServer(_fcmToken!));
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'getToken failed', e);
    }

    await _initLocalNotifications();
    _setupMessageHandlers();
  }

  /// Синхронизировать токен с сервером.
  Future<void> syncToken() async {
    if (_fcmToken != null) {
      await _saveTokenToServer(_fcmToken!);
    }
  }

  Future<String> _getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'ios_unknown';
      } else if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      }

      return 'unknown';
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'getDeviceId failed', e);
      return 'unknown';
    }
  }

  Future<void> _saveTokenToServer(String token) async {
    try {
      final deviceId = await _getDeviceId();

      final result = await ApiService.post('/api/user/save-push-token', {
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'device_id': deviceId,
      });

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'save-push-token failed: ${result.errorOrNull?.message}',
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fcm_token', token);
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'saveTokenToServer failed', e);
    }
  }

  Future<void> _initLocalNotifications() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'beauty_rosha_channel_v2',
          'Бьюти Роща',
          description: 'Уведомления о заказах, акциях и новинках',
          importance: Importance.high,
        ),
      );
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_notification',
    );
    const iosSettings = DarwinInitializationSettings();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );
  }

  void _onNotificationResponse(NotificationResponse response) {
    handlePayload(response.payload);
  }

  void _setupMessageHandlers() {
    FirebaseMessaging.onMessage.listen((message) {
      _maybeUpdateSupportBadge(message);
      _showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _maybeUpdateSupportBadge(message);
      final link = extractLink(message.data);
      AppLogger.info(
        _logTag,
        'onMessageOpenedApp: link=$link data=${message.data}',
      );
      _reportClick(message.data);
      if (link != null && link.isNotEmpty) {
        _dispatch(link);
      }
    });

    _messaging!.getInitialMessage().then((message) {
      if (message != null) {
        _maybeUpdateSupportBadge(message);
        final link = extractLink(message.data);
        AppLogger.info(
          _logTag,
          'getInitialMessage: link=$link data=${message.data}',
        );
        _reportClick(message.data);
        if (link != null && link.isNotEmpty) {
          _dispatch(link);
        }
      }
    });
  }

  /// Обновляет бейдж поддержки, если пуш относится к поддержке.
  /// Работает как через Provider (глобальный appNavigatorKey), так и без
  /// контекста (если приложение ещё не готово — ничего не делаем).
  void _maybeUpdateSupportBadge(RemoteMessage message) {
    try {
      final data = message.data;
      final type = data['type'];
      if (type != 'support') {
        return;
      }

      final ctx = appNavigatorKey.currentContext;
      if (ctx == null) return;

      final count = int.tryParse('${data['count'] ?? ''}');
      Provider.of<SupportBadgeProvider>(
        ctx,
        listen: false,
      ).increment(count: count);
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'support badge update failed: $e');
    }
  }

  /// Единая точка доставки ссылки из push.
  /// Если слушатель (MainShell) уже установлен — отдаём сразу,
  /// иначе сохраняем в `_pendingLink` и обработаем позже
  /// через `processPendingLink`.
  /// Извлекает link из data пуша с fallback:
  /// link -> data.link -> product_id -> category_id.
  ///
  /// Публичный (не только для обработчиков): единая точка разбора payload
  /// пуша, используется в тестах.
  String? extractLink(Map<String, dynamic> data) {
    final direct = data['link'] as String?;
    if (direct != null && direct.isNotEmpty) return direct;

    final nested = data['data'];
    if (nested is Map && nested['link'] is String) {
      final n = nested['link'] as String;
      if (n.isNotEmpty) return n;
    }

    final pid = data['product_id'];
    if (pid != null) {
      final slug = data['slug'] ?? data['product_slug'];
      return slug != null ? '/product/$slug' : '/product/$pid';
    }

    final cid = data['category_id'];
    if (cid != null) return '/catalog?category=$cid';

    return null;
  }

  void _dispatch(String link) {
    if (onNotificationTap != null) {
      onNotificationTap!(link);
    } else {
      _pendingLink = link;
    }
  }

  /// Отправляет событие клика по пушу (A/B CTR).
  /// Fire-and-forget: не блокирует навигацию, ошибки только в лог.
  /// Поля type/target_id/sent_date — из extra (backend = источник истины).
  void _reportClick(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final targetId = data['target_id'];
    final sentDate = data['sent_date'] as String?;

    if (type == null ||
        type.isEmpty ||
        targetId == null ||
        sentDate == null ||
        sentDate.isEmpty) {
      AppLogger.info(
        _logTag,
        'push-click: skip (type=$type, target_id=$targetId, '
        'sent_date=$sentDate)',
      );
      return;
    }

    final body = <String, dynamic>{
      'type': type,
      'target_id': targetId is int
          ? targetId
          : int.tryParse(targetId.toString()) ?? 0,
      'sent_date': sentDate,
    };

    AppLogger.info(_logTag, 'push-click: $body');

    ApiService.post('/api/notifications/push-click', body)
        .then((result) {
          if (result.isSuccess) {
            AppLogger.info(_logTag, 'push-click: OK');
          } else {
            AppLogger.warning(
              _logTag,
              'push-click: failed ${result.errorOrNull}',
            );
          }
        })
        .catchError((Object e) {
          AppLogger.warning(_logTag, 'push-click: exception $e');
        });
  }

  /// Вызывается из `MainShell` в postFrameCallback — отдаёт отложенную
  /// ссылку, если она накопилась до готовности UI.
  static void processPendingLink(BuildContext context) {
    final link = _pendingLink;
    if (link == null) return;

    _pendingLink = null;

    if (onNotificationTap != null) {
      onNotificationTap!(link);
      return;
    }

    // Fallback — если по какой-то причине слушатель ещё не установлен,
    // отдаём напрямую в DeepLinkHandler.
    final uri = Uri.tryParse(link);
    if (uri != null) {
      DeepLinkHandler.handleUri(uri);
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final link = message.data['link'] as String?;

    const androidDetails = AndroidNotificationDetails(
      'beauty_rosha_channel_v2',
      'Бьюти Роща',
      channelDescription: 'Уведомления о заказах, акциях и новинках',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_notification',
      color: Color(0xFFDD1847),
      colorized: true,
    );

    final payloadMap = <String, dynamic>{'link': link ?? '', ...message.data};

    await _localNotifications.show(
      id: message.messageId.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(payloadMap),
    );

    if (link != null && link.isNotEmpty) {
      Future<void>.delayed(const Duration(seconds: 1), () {
        _dispatch(link);
      });
    }
  }

  /// Обрабатывает payload локального уведомления / пуша: репортит клик
  /// и доставляет ссылку через [onNotificationTap] или `_pendingLink`.
  ///
  /// Публичный, чтобы тесты и внешние точки входа могли передавать payload
  /// без платформенных плагинов уведомлений.
  void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;

    String? link;

    try {
      final data = jsonDecode(payload);

      if (data is Map<String, dynamic>) {
        _reportClick(data);

        link = data['link'] as String?;

        if (link == null || link.isEmpty) {
          // Только строка: число/объект в nested link — не ссылка.
          final nested = data['data'];
          if (nested is Map) {
            final nestedLink = nested['link'];
            if (nestedLink is String && nestedLink.isNotEmpty) {
              link = nestedLink;
            }
          }
        }
      }
    } on Exception catch (_) {
      if (payload.startsWith('/') || payload.startsWith('http')) {
        link = payload;
      }
    }

    if (link != null && link.isNotEmpty) {
      _dispatch(link);
    }
  }

  /// Удалить токен (logout).
  Future<void> deleteToken() async {
    try {
      await _messaging?.deleteToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('fcm_token');
      _fcmToken = null;
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'deleteToken failed', e);
    }
  }
}
