// lib/services/notification_event_service.dart

import 'package:beauty_rosha/providers/notification_provider.dart';

/// Event-шина уведомлений (StreamController, счётчик).
class NotificationEventService {
  /// Singleton-фабрика.
  factory NotificationEventService() => _instance;
  NotificationEventService._internal();
  static final NotificationEventService _instance =
      NotificationEventService._internal();

  /// Сообщает подписчикам о прочтении (count).
  void notifyRead({int count = 0}) {
    final bus = NotificationEventBus();
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    bus.add(NotificationReadEvent(count: count));
  }

  /// Освобождает StreamController.
  void dispose() {
    final bus = NotificationEventBus();
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    bus.dispose();
  }
}
