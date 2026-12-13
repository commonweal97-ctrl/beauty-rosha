import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/support_message.dart
/// Сообщение чата поддержки (серверное или локальное — оптимистичное).
class SupportMessage {
  /// Создаёт сообщение.
  SupportMessage({
    required this.id,
    required this.createdAt,
    required this.isMine,
    this.userId,
    this.message,
    this.attachmentUrl,
    this.attachmentName,
    this.isPending = false,
    this.isFailed = false,
    this.isSent = false,
    this.tempId,
  });

  /// Парсит из JSON (`id`, `message`, `attachment_url`, `created_at`).
  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    final rawMessage = asString(json['message']) ?? '';

    String? attachmentUrl;
    String? attachmentName;
    var cleanMessage = rawMessage;

    final regex = RegExp(r'\[Файл:\s*(.+?)\]\((.+?)\)');
    final match = regex.firstMatch(rawMessage);

    if (match != null) {
      attachmentName = match.group(1) ?? '';
      attachmentUrl = match.group(2) ?? '';
      cleanMessage = rawMessage.replaceAll(match.group(0) ?? '', '').trim();
    }

    if (json['attachment_url'] != null &&
        json['attachment_url'].toString().isNotEmpty) {
      attachmentUrl = asString(json['attachment_url']);
    }
    if (json['attachment_name'] != null &&
        json['attachment_name'].toString().isNotEmpty) {
      attachmentName = asString(json['attachment_name']);
    }

    if (json['file_path'] != null && json['file_path'].toString().isNotEmpty) {
      attachmentUrl = json['file_path'].toString();
    }
    if (json['file_name'] != null && json['file_name'].toString().isNotEmpty) {
      attachmentName = json['file_name'].toString();
    }

    return SupportMessage(
      id: asInt(json['id']) ?? 0,
      userId: asInt(json['user_id']),
      message: cleanMessage.isEmpty ? null : cleanMessage,
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      createdAt:
          asString(json['created_at']) ?? DateTime.now().toIso8601String(),
      isMine: json['user_id'] != null,
      isSent: true,
    );
  }

  /// ID сообщения (0 — локальное).
  final int id;

  /// ID пользователя.
  final int? userId;

  /// Текст.
  final String? message;

  /// URL вложения.
  final String? attachmentUrl;

  /// Имя вложения.
  final String? attachmentName;

  /// Дата создания.
  final String createdAt;

  /// Моё ли сообщение (`isMine`).
  final bool isMine;

  /// Отправляется (оптимистично).
  final bool isPending;

  /// Ошибка отправки.
  final bool isFailed;

  /// Отправлено (сервер).
  final bool isSent;

  /// Временный ID (для сопоставления локального с серверным).
  final String? tempId;

  /// Копия с изменёнными полями (immutable).
  SupportMessage copyWith({
    int? id,
    int? userId,
    String? message,
    String? attachmentUrl,
    String? attachmentName,
    String? createdAt,
    bool? isMine,
    bool? isPending,
    bool? isFailed,
    bool? isSent,
    String? tempId,
  }) {
    return SupportMessage(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      message: message ?? this.message,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      attachmentName: attachmentName ?? this.attachmentName,
      createdAt: createdAt ?? this.createdAt,
      isMine: isMine ?? this.isMine,
      isPending: isPending ?? this.isPending,
      isFailed: isFailed ?? this.isFailed,
      isSent: isSent ?? this.isSent,
      tempId: tempId ?? this.tempId,
    );
  }

  /// Вложение — файл.
  bool get isFile =>
      attachmentUrl != null &&
      attachmentName != null &&
      attachmentUrl!.isNotEmpty &&
      attachmentName!.isNotEmpty;

  /// Вложение — изображение.
  bool get isImage =>
      isFile &&
      RegExp(
        r'\.(jpg|jpeg|png|gif|webp|heic|heif|bmp)$',
        caseSensitive: false,
      ).hasMatch(attachmentName!);

  /// URL для отображения (CDN/локальный).
  String get displayUrl {
    if (attachmentUrl == null || attachmentUrl!.isEmpty) return '';

    if (tempId != null &&
        !attachmentUrl!.startsWith('http') &&
        !attachmentUrl!.startsWith('/uploads')) {
      return attachmentUrl!;
    }

    if (attachmentUrl!.startsWith('http')) {
      return attachmentUrl!;
    }

    var fileParam = attachmentUrl!;
    if (fileParam.startsWith('/')) {
      fileParam = fileParam.substring(1);
    }
    if (fileParam.startsWith('uploads/support/')) {
      fileParam = fileParam.substring('uploads/support/'.length);
    }

    return '${ApiConfig.baseUrl}/api/support/file?file=${Uri.encodeComponent(fileParam)}';
  }
}
