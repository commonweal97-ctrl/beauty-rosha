// lib/providers/auth_provider.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/user.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/crashlytics_service.dart';
import 'package:beauty_rosha/services/push_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер авторизации: user, login/logout, сессия.
class AuthProvider extends ChangeNotifier {
  static const _logTag = 'AuthProvider';

  User _user = User(id: 0);
  bool _isLoading = false;
  String? _error;
  bool _disposed = false;

  /// Текущий пользователь (id=0 — гость).
  User get user => _user;

  /// Загрузка (login/refresh).
  bool get isLoading => _isLoading;

  /// Авторизован?
  bool get isLoggedIn => _user.id > 0;

  /// Ошибка последней операции.
  String? get error => _error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Ozon-fix: обновить имя (после /api/user/update-name).
  void updateName(String name) {
    _user = _user.copyWith(name: name);
    _safeNotify();
  }

  // ========================================================================
  // ПРОВЕРКА АВТОРИЗАЦИИ ПРИ ЗАПУСКЕ
  // ========================================================================

  /// Проверить сессию (refresh-token / cookie).
  Future<void> checkAuth() async {
    _isLoading = true;
    _safeNotify();

    try {
      await ApiService.loadCookies();

      final prefs = await SharedPreferences.getInstance();

      final savedUserId = prefs.getInt('userId') ?? 0;
      final savedName = prefs.getString('userName') ?? '';
      final savedEmail = prefs.getString('userEmail') ?? '';

      // ВАЖНО: запрос всегда — cookie могут прийти из web-auth
      // (без prefs.remember_token)
      try {
        final result = await ApiService.get(
          '/api/auth/check',
          forceRefresh: true,
        );

        if (result.isSuccess) {
          final data = result.valueOrNull?['data'];
          if (data is Map && data['is_logged_in'] == true) {
            _user = User(
              id: (data['user_id'] as int?) ?? savedUserId,
              name: (data['user_name'] as String?) ?? savedName,
              email: (data['user_email'] as String?) ?? savedEmail,
            );

            await prefs.setInt('userId', _user.id);
            await prefs.setBool('isLoggedIn', true);
            if (_user.name != null) {
              await prefs.setString('userName', _user.name!);
            }
            if (_user.email != null) {
              await prefs.setString('userEmail', _user.email!);
            }

            await CrashlyticsService.setUserIdentifier(_user.id.toString());
            await CrashlyticsService.log('User authenticated: ${_user.id}');

            unawaited(PushService().syncToken());

            _isLoading = false;
            _safeNotify();
            return;
          }
        } else {
          AppLogger.warning(
            _logTag,
            'checkAuth API failed: ${result.errorOrNull?.message}',
          );
        }
      } on Exception catch (e, stackTrace) {
        AppLogger.error(_logTag, 'checkAuth failed', e, stackTrace);
        await CrashlyticsService.recordError(
          e,
          stackTrace,
          reason: 'Auth check failed',
        );

        if (savedUserId > 0) {
          _user = User(id: savedUserId, name: savedName, email: savedEmail);

          await CrashlyticsService.setUserIdentifier(savedUserId.toString());

          unawaited(PushService().syncToken());
          _isLoading = false;
          _safeNotify();
          return;
        }
      }

      // Ничего не нашли — пользователь не авторизован
      _user = User(id: 0);
      _isLoading = false;
      _safeNotify();
    } on Exception catch (e) {
      AppLogger.error(_logTag, 'checkAuth outer error', e, StackTrace.current);
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Установить авторизацию (после login/otp/call).
  void setLoggedIn({
    required bool isLoggedIn,
    int? userId,
    String? name,
    String? email,
    String? phone,
    String? token,
  }) {
    if (isLoggedIn) {
      _user = User(
        id: userId ?? _user.id,
        name: name ?? _user.name,
        email: email ?? _user.email,
        phone: phone ?? _user.phone,
      );
    } else {
      _user = User(id: 0);
    }
    _safeNotify();
  }

  /// Выход (logout): очистка сессии.
  Future<void> logout() async {
    await CrashlyticsService.log('User logged out: ${_user.id}');

    _user = User(id: 0);
    _safeNotify();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cached_qr_card');
    await prefs.remove('remember_token');
    await prefs.remove('userId');
    await prefs.remove('userName');
    await prefs.remove('userEmail');
    await prefs.remove('userPhone');
    await prefs.setBool('isLoggedIn', false);

    // ВАЖНО: сначала дожидаемся ответа сервера (он удаляет remember_token
    // и убивает сессию). Иначе clearSession() закроет client до отправки,
    // и hot reload восстановит старую сессию.
    try {
      final r = await ApiService.post(
        '/api/auth/logout',
        {},
      ).timeout(const Duration(seconds: 5));
      if (r.isFailure) {
        AppLogger.warning(
          _logTag,
          'logout API failed: ${r.errorOrNull?.message}',
        );
      }
    } on Exception catch (_) {
      // Сервер недоступен — всё равно чистим локально
    }

    await ApiService.clearSession();

    await CrashlyticsService.setUserIdentifier('');
  }

  // ========================================================================
  // ОШИБКИ
  // ========================================================================

  /// Сбросить ошибку.
  void clearError() {
    if (_error != null) {
      _error = null;
      _safeNotify();
    }
  }
}
