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
    NotificationEventBus().add(NotificationReadEvent(count: count));
  }

  /// Освобождает StreamController.
  void dispose() {
    NotificationEventBus().dispose();
  }
}
