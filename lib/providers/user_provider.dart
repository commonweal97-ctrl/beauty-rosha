// lib/providers/user_provider.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер пользователя: phone/email/name (профиль).
class UserProvider extends ChangeNotifier {
  static const _logTag = 'UserProvider';

  // Ключи совпадают с AuthService.clearLogin() — logout чистит и кэш профиля
  static const _kPhone = 'userPhone';
  static const _kEmail = 'userEmail';
  static const _kName = 'userName';

  String _phone = '';
  String _email = '';
  String _name = '';
  bool _isLoading = true;
  String? _error;
  bool _hydrated = false;

  /// Телефон.
  String get phone => _phone;

  /// Email.
  String get email => _email;

  /// Имя.
  String get name => _name;

  /// Загрузка.
  bool get isLoading => _isLoading;

  /// Ошибка последней операции.
  String? get error => _error;

  /// Синхронная гидратация из SharedPreferences — вызывать на старте,
  /// ДО первого показа экрана с телефоном (ЛК → Настройки).
  Future<void> hydrateFromCache() async {
    if (_hydrated) return;
    final prefs = await SharedPreferences.getInstance();
    _phone = prefs.getString(_kPhone) ?? '';
    _email = prefs.getString(_kEmail) ?? '';
    _name = prefs.getString(_kName) ?? '';
    _hydrated = true;
    if (_phone.isNotEmpty || _email.isNotEmpty || _name.isNotEmpty) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPhone, _phone);
    await prefs.setString(_kEmail, _email);
    await prefs.setString(_kName, _name);
  }

  /// Загрузить данные пользователя (API, кэш).
  Future<void> loadUserData({bool forceRefresh = false}) async {
    if (!_hydrated) await hydrateFromCache();

    final hasData = _phone.isNotEmpty || _email.isNotEmpty || _name.isNotEmpty;
    if (!hasData || forceRefresh) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    final result = await ApiService.get('/api/user/info');

    if (result.isFailure) {
      _error = result.errorOrNull?.userMessage ?? 'Ошибка загрузки';
      AppLogger.warning(
        _logTag,
        'loadUserData failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is Map) {
        final newPhone = (data['phone'] ?? '').toString();
        final newEmail = (data['email'] ?? '').toString();
        final newName = (data['name'] ?? '').toString();

        if (newPhone.isNotEmpty) _phone = newPhone;
        if (newEmail.isNotEmpty) _email = newEmail;
        if (newName.isNotEmpty) _name = newName;

        await _persist();
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Обновить email (persist).
  void updateEmail(String newEmail) {
    _email = newEmail;
    _persist();
    notifyListeners();
  }

  /// Обновить телефон (persist).
  void updatePhone(String newPhone) {
    _phone = newPhone;
    _persist();
    notifyListeners();
  }
}
