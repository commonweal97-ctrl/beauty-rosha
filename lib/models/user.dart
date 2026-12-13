import 'package:beauty_rosha/core/json_utils.dart';

/// Пользователь (профиль/сессия).
class User {
  /// Создаёт пользователя.
  User({
    required this.id,
    this.name,
    this.phone,
    this.email,
    this.role,
    this.avatar,
    this.fcmToken,
  });

  /// Парсит из JSON (`id`, `name`, `phone`, `email`, `avatar`, `role`).
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']),
      phone: asString(json['phone']),
      email: asString(json['email']),
      role: asString(json['role']),
      avatar: asString(json['avatar']),
      fcmToken: asString(json['fcm_token']),
    );
  }

  /// ID (0 — гость).
  final int id;

  /// Имя.
  final String? name;

  /// Телефон.
  final String? phone;

  /// Email.
  final String? email;

  /// Роль (`user`/`admin`).
  final String? role;

  /// Аватар (URL).
  final String? avatar;

  /// FCM-токен (push).
  final String? fcmToken;

  /// Копия с изменёнными полями (immutable).
  User copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    String? role,
    String? avatar,
    String? fcmToken,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      avatar: avatar ?? this.avatar,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  /// Авторизован (`id > 0`).
  bool get isLoggedIn => id > 0;
}
