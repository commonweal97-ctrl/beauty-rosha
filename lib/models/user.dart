import 'package:beauty_rosha/core/json_utils.dart';

class User {
  final int id;
  final String? name;
  final String? phone;
  final String? email;
  final String? role;
  final String? avatar;
  final String? fcmToken;

  User({
    required this.id,
    this.name,
    this.phone,
    this.email,
    this.role,
    this.avatar,
    this.fcmToken,
  });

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

  bool get isLoggedIn => id > 0;
}
