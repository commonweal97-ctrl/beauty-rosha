import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/support_ticket.dart
/// Тикет поддержки (`/api/support/my-tickets`).
class SupportTicket {
  /// Создаёт тикет.
  SupportTicket({
    required this.id,
    required this.subject,
    required this.status,
    required this.unread,
    required this.createdAt,
    this.updatedAt,
  });

  /// Парсит из JSON (`id`, `subject`, `status`, `unread`).
  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: asInt(json['id']) ?? 0,
      subject: asString(json['subject']) ?? 'Без темы',
      status: asString(json['status']) ?? 'open',
      unread: asInt(json['unread']) ?? 0,
      createdAt: asString(json['created_at']) ?? '',
      updatedAt: asString(json['updated_at']),
    );
  }

  /// ID.
  final int id;

  /// Тема.
  final String subject;

  /// Статус (`open`/`closed`/…).
  final String status;

  /// Непрочитанных.
  final int unread;

  /// Создан.
  final String createdAt;

  /// Обновлён.
  final String? updatedAt;

  /// Текст статуса (рус.).
  String get statusText {
    switch (status) {
      case 'open':
        return 'В работе';
      case 'waiting_reply':
        return 'Ждёт ответа';
      case 'closed':
        return 'Закрыт';
      default:
        return status;
    }
  }

  /// Закрыт.
  bool get isClosed => status == 'closed';
}
