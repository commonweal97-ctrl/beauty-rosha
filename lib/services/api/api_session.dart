import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Сессия API: cookies (загрузка/сохранение/заголовки/CSRF).
class ApiSession {
  static const _logTag = 'ApiSession';
  static const _cookiePersistDebounce = Duration(seconds: 5);

  static String? _cookies;
  static DateTime? _lastCookiePersist;
  static Future<void>? _cookiesLoadingFuture;

  /// Текущие cookies (сессия).
  static String? get cookies => _cookies;

  /// Загружает cookies из SharedPreferences (idempotent, дебаунс).
  static Future<void> load() {
    return _cookiesLoadingFuture ??= _doLoad().timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        _cookiesLoadingFuture = null;
        AppLogger.warning(
          _logTag,
          'loadCookies timeout (2s), cookies not loaded',
        );
      },
    );
  }

  /// Сброс кэша загрузки cookies (тесты).
  static void reset() {
    _cookiesLoadingFuture = null;
    _cookies = null;
  }

  static Future<void> _doLoad() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('remember_token');
      final savedCookies = prefs.getString('saved_cookies');

      final cookieMap = <String, String>{};

      if (savedCookies != null && savedCookies.isNotEmpty) {
        for (final cookie in savedCookies.split('; ')) {
          final parts = cookie.split('=');
          if (parts.length >= 2) {
            cookieMap[parts[0]] = parts.sublist(1).join('=');
          }
        }
      }

      if (savedToken != null && savedToken.isNotEmpty) {
        cookieMap['remember_token'] = savedToken;
      }

      _cookies = cookieMap.entries.map((e) => '${e.key}=${e.value}').join('; ');
      AppLogger.info(_logTag, 'Cookies loaded (${cookieMap.length} entries)');
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadCookies failed', e, st);
      _cookiesLoadingFuture = null;
    }
  }

  static Future<void> _persist({bool force = false}) async {
    if (_cookies == null || _cookies!.isEmpty) return;

    final now = DateTime.now();
    if (!force &&
        _lastCookiePersist != null &&
        now.difference(_lastCookiePersist!) < _cookiePersistDebounce) {
      return;
    }
    _lastCookiePersist = now;

    try {
      final prefs = await SharedPreferences.getInstance();
      final cookieMap = <String, String>{};
      for (final cookie in _cookies!.split('; ')) {
        final parts = cookie.split('=');
        if (parts.length >= 2) {
          cookieMap[parts[0]] = parts.sublist(1).join('=');
        }
      }

      final clean = cookieMap.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
      await prefs.setString('saved_cookies', clean);

      final token = cookieMap['remember_token'];
      if (token != null && token.isNotEmpty) {
        await prefs.setString('remember_token', token);
      }
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'persistCookies failed', e, st);
    }
  }

  /// Сохранить cookies из ответа (Set-Cookie).
  static void save(http.BaseResponse response) {
    final setCookie = response.headers['set-cookie'];
    if (setCookie == null) return;

    final newCookies = setCookie
        .split(',')
        .map((c) => c.trim().split(';').first.trim())
        .where((c) => c.contains('='))
        .join('; ');

    if (newCookies.isEmpty) return;

    final cookieMap = <String, String>{};

    if (_cookies != null && _cookies!.isNotEmpty) {
      for (final cookie in _cookies!.split('; ')) {
        final parts = cookie.split('=');
        if (parts.length >= 2) {
          cookieMap[parts[0]] = parts.sublist(1).join('=');
        }
      }
    }

    for (final cookie in newCookies.split('; ')) {
      final parts = cookie.split('=');
      if (parts.length >= 2) {
        cookieMap[parts[0]] = parts.sublist(1).join('=');
      }
    }

    _cookies = cookieMap.entries.map((e) => '${e.key}=${e.value}').join('; ');
    _persist();
  }

  /// Заголовки запроса (Content-Type, User-Agent, Cookie, X-CSRF-Token).
  static Map<String, String> get headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'User-Agent': 'BeautyRosha/1.0 (Flutter; Dart)',
    };

    if (_cookies != null && _cookies!.isNotEmpty) {
      headers['Cookie'] = _cookies!;

      for (final cookie in _cookies!.split('; ')) {
        if (cookie.startsWith('csrf_token=')) {
          headers['X-CSRF-Token'] = cookie.replaceFirst('csrf_token=', '');
          break;
        }
      }
    }

    return headers;
  }

  /// Устанавливает cookie (после логина/сессии).
  static Future<void> setCookie(String cookie) async {
    final parts = cookie.split('=');
    if (parts.length < 2) return;

    final key = parts[0];
    final value = parts.sublist(1).join('=');

    final cookieMap = <String, String>{};
    if (_cookies != null && _cookies!.isNotEmpty) {
      for (final c in _cookies!.split('; ')) {
        final p = c.split('=');
        if (p.length >= 2) {
          cookieMap[p[0]] = p.sublist(1).join('=');
        }
      }
    }
    cookieMap[key] = value;
    _cookies = cookieMap.entries.map((e) => '${e.key}=${e.value}').join('; ');

    await _persist(force: true);
  }
}
