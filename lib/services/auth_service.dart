// lib/services/auth_service.dart
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Аутентификация: сессия, токен, биометрия.

/// Сервис авторизации (биометрия, логин, remember_token, refresh).
class AuthService {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  /// Биометрия с fallback на код-пароль (стандартное поведение iOS)
  static Future<bool> authenticateWithBiometrics(String reason) async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!canCheck) return false;
      return await _localAuth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    }
  }

  /// Есть ли биометрия.
  static Future<bool> hasBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      return canCheck;
    } on Exception {
      return false;
      // local_auth platform channel может бросать Error (type mismatch
      // на некоторых устройствах) — внешний плагин, биометрия не критична.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return false;
    }
  }

  /// Доступные типы биометрии.
  static Future<List<BiometricType>> getBiometricTypes() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on Exception {
      return [];
    }
  }

  // Сохранение состояния входа
  /// Сохранить логин (сессия).
  static Future<void> saveLogin({
    required int userId,
    String? name,
    String? phone,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setInt('userId', userId);
    if (name != null) await prefs.setString('userName', name);
    if (phone != null) await prefs.setString('userPhone', phone);
    if (email != null) await prefs.setString('userEmail', email);
  }

  /// Сохранённый логин.
  static Future<Map<String, dynamic>?> getSavedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) return null;
    return {
      'userId': prefs.getInt('userId') ?? 0,
      'userName': prefs.getString('userName') ?? '',
      'userPhone': prefs.getString('userPhone') ?? '',
      'userEmail': prefs.getString('userEmail') ?? '',
    };
  }

  /// Авторизован?
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  /// Сохранить remember_token.
  static Future<void> saveRememberToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('remember_token', token);
  }

  /// remember_token.
  static Future<String?> getRememberToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('remember_token');
  }

  /// Обновить remember_token (POST /api/auth/refresh-token).
  /// Возвращает новый токен (и сохраняет в prefs) или null.
  static Future<String?> refreshToken() async {
    final result = await ApiService.post('/api/auth/refresh-token', {});
    if (result.isFailure) return null;

    final data = result.valueOrNull;
    if (data == null) return null;
    final nested = data['data'];
    final nestedMap = nested is Map<String, dynamic> ? nested : null;
    final newToken =
        data['remember_token'] as String? ??
        data['token'] as String? ??
        nestedMap?['remember_token'] as String? ??
        nestedMap?['token'] as String? ??
        '';
    if (newToken.isEmpty) return null;
    await saveRememberToken(newToken);
    return newToken;
  }

  /// Текущий remember_token: prefs → cookies (fallback).
  static Future<String> currentToken() async {
    final fromPrefs = await getRememberToken() ?? '';
    if (fromPrefs.isNotEmpty) return fromPrefs;
    final cookies = ApiService.cookies;
    if (cookies == null || cookies.isEmpty) return '';
    for (final c in cookies.split('; ')) {
      if (c.startsWith('remember_token=')) {
        return c.replaceFirst('remember_token=', '');
      }
    }
    return '';
  }

  /// Очистить логин.
  static Future<void> clearLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isLoggedIn');
    await prefs.remove('userId');
    await prefs.remove('userName');
    await prefs.remove('userPhone');
    await prefs.remove('userEmail');
    await prefs.remove('remember_token');
    await prefs.remove('saved_cookies');
  }
}
