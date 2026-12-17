// lib/providers/bonus_provider.dart
import 'dart:async';
import 'dart:convert';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/bonus_rate.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер бонусов: balance, bonusRate, expiring batches.
class BonusProvider extends ChangeNotifier {
  static const _logTag = 'BonusProvider';

  int _balance = 0;
  BonusRate? _bonusRate;
  bool _isLoading = false;
  bool _isLoaded = false;

  // Истекающие бонусы
  List<Map<String, dynamic>> _expiringBatches = [];
  int _totalExpiringSoon = 0;
  bool _isExpiringLoading = false;

  // История бонусов (единая точка, правило 100)
  List<Map<String, dynamic>> _history = [];
  int _totalHistory = 0;
  bool _hasMoreHistory = false;
  int _historyPage = 1;
  bool _isHistoryLoading = false;

  // Кэш
  static const String _cacheKey = 'cached_bonus_balance';
  static const String _cacheTimeKey = 'cached_bonus_balance_time';
  static const String _cacheRateKey = 'cached_bonus_rate';
  static const int _cacheTtlSeconds = 300; // 5 минут

  /// Баланс бонусов (RUB).
  int get balance => _balance;

  /// Курс бонуса (из API `bonus_rate`). null — ещё не загружен.
  BonusRate? get bonusRate => _bonusRate;

  /// Загрузка баланса.
  bool get isLoading => _isLoading;

  /// Баланс загружен.
  bool get isLoaded => _isLoaded;

  /// Батчи, истекающие скоро.
  List<Map<String, dynamic>> get expiringBatches => _expiringBatches;

  /// Сумма истекающих скоро.
  int get totalExpiringSoon => _totalExpiringSoon;

  /// Загрузка истекающих.
  bool get isExpiringLoading => _isExpiringLoading;

  /// История бонусов (начисления/списания).
  List<Map<String, dynamic>> get history => _history;

  /// Всего записей истории.
  int get totalHistory => _totalHistory;

  /// Есть ещё записи (пагинация).
  bool get hasMoreHistory => _hasMoreHistory;

  /// Загрузка истории.
  bool get isHistoryLoading => _isHistoryLoading;

  /// Загрузка баланса с кешированием.
  Future<void> loadBalance({bool forceRefresh = false}) async {
    if (_isLoading) return;

    if (!forceRefresh) {
      final cached = await _loadFromCache();
      if (cached != null && cached.rate != null) {
        _balance = cached.balance;
        _bonusRate = cached.rate;
        _isLoaded = true;
        AppLogger.info(_logTag, 'loaded from cache = $_balance');
        notifyListeners();
        return;
      }
    }

    _isLoading = true;
    notifyListeners();

    var loaded = false;

    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        final result = await ApiService.get(
          '/api/bonus/balance',
          forceRefresh: true,
        );

        if (result.isSuccess) {
          final data = result.valueOrNull?['data'];
          if (data is Map) {
            _balance = asInt(data['points']) ?? 0;
            final rawRate = data['bonus_rate'];
            if (rawRate is Map) {
              _bonusRate = BonusRate.fromJson(
                Map<String, dynamic>.from(rawRate),
              );
            }
            _isLoaded = true;
            loaded = true;
            await _saveToCache(_balance, _bonusRate);
            AppLogger.info(_logTag, 'balance loaded from API = $_balance');
            break;
          }
        } else {
          AppLogger.warning(
            _logTag,
            'loadBalance attempt ${attempt + 1} failed: '
            '${result.errorOrNull?.message}',
          );
        }

        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    } on Exception catch (e) {
      AppLogger.error(_logTag, 'loadBalance unexpected error', e);
    }

    // Fallback на кэш
    if (!loaded) {
      final cached = await _loadFromCache();
      if (cached != null) {
        _balance = cached.balance;
        _bonusRate = cached.rate ?? _bonusRate;
        _isLoaded = true;
        AppLogger.info(_logTag, 'fallback to cache = $_balance');
      }
    }

    _isLoading = false;
    notifyListeners();

    // SSOT: вместе с балансом подтягиваем «скоро сгорят» (сервер /api/bonus/expiring),
    // чтобы плашка на профиле появлялась сразу, а не после клика на историю.
    unawaited(loadExpiringBatches());
  }

  /// Загрузка информации об истекающих бонусах.
  Future<void> loadExpiringBatches({bool forceRefresh = false}) async {
    if (_isExpiringLoading) return;

    _isExpiringLoading = true;
    notifyListeners();

    final result = await ApiService.get(
      '/api/bonus/expiring',
      forceRefresh: forceRefresh,
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadExpiringBatches failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is Map) {
        _expiringBatches = (data['batches'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(Map<String, dynamic>.from)
            .toList();
        _totalExpiringSoon = asInt(data['total_expiring_soon']) ?? 0;

        AppLogger.info(
          _logTag,
          'expiring batches loaded = ${_expiringBatches.length}, '
          'soon = $_totalExpiringSoon',
        );
      }
    }

    _isExpiringLoading = false;
    notifyListeners();
  }

  /// Загрузка истории бонусов (пагинация, /api/bonus/history).
  Future<void> loadHistory({bool forceRefresh = false}) async {
    if (_isHistoryLoading) return;
    _isHistoryLoading = true;
    notifyListeners();

    final result = await ApiService.get(
      '/api/bonus/history',
      queryParams: {'page': _historyPage, 'limit': 20},
      forceRefresh: forceRefresh,
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadHistory failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is Map) {
        final items = asList<Map<String, dynamic>>(data['items']) ?? const [];
        _history.addAll(items);
        _totalHistory = asInt(data['total']) ?? 0;
        _hasMoreHistory = _history.length < _totalHistory;
        _historyPage++;
      }
    }

    _isHistoryLoading = false;
    notifyListeners();
  }

  /// Сброс истории (для повторного открытия).
  void resetHistory() {
    _history = [];
    _totalHistory = 0;
    _hasMoreHistory = false;
    _historyPage = 1;
    notifyListeners();
  }

  /// Ручная установка баланса (при начислении/списании).
  void setBalance(int balance) {
    _balance = balance;
    _isLoaded = true;
    AppLogger.info(_logTag, 'balance set manually = $_balance');
    _saveToCache(_balance, _bonusRate);
    notifyListeners();
  }

  /// Увеличение баланса (начисление).
  void addBonus(int amount) {
    _balance += amount;
    AppLogger.info(_logTag, 'added $amount, new balance = $_balance');
    _saveToCache(_balance, _bonusRate);
    notifyListeners();
  }

  /// Уменьшение баланса (списание).
  void spendBonus(int amount) {
    _balance -= amount;
    if (_balance < 0) _balance = 0;
    AppLogger.info(_logTag, 'spent $amount, new balance = $_balance');
    _saveToCache(_balance, _bonusRate);
    notifyListeners();
  }

  /// Очистка кеша.
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheTimeKey);
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'clearCache prefs failed', e);
    }

    _balance = 0;
    _isLoaded = false;
    _expiringBatches = [];
    _totalExpiringSoon = 0;
    AppLogger.info(_logTag, 'cache cleared');
    notifyListeners();
  }

  // ========== Приватные методы кеширования ==========

  Future<void> _saveToCache(int balance, BonusRate? rate) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_cacheKey, balance);
      await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
      if (rate != null) {
        await prefs.setString(_cacheRateKey, jsonEncode(rate.toJson()));
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'saveToCache failed', e);
    }
  }

  Future<({int balance, BonusRate? rate})?> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedTime = prefs.getInt(_cacheTimeKey);
      if (cachedTime == null) return null;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - cachedTime > _cacheTtlSeconds * 1000) return null;
      final balance = prefs.getInt(_cacheKey);
      if (balance == null) return null;
      BonusRate? rate;
      final rawRate = prefs.getString(_cacheRateKey);
      if (rawRate != null) {
        try {
          final decoded = jsonDecode(rawRate);
          if (decoded is Map) {
            rate = BonusRate.fromJson(Map<String, dynamic>.from(decoded));
          }
        } on Exception {
          rate = null;
        }
      }
      return (balance: balance, rate: rate);
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadFromCache failed', e);
      return null;
    }
  }
}
