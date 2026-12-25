// lib/providers/currency_provider.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/currency_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер валюты: currency/rate, symbol, конвертация.
class CurrencyProvider extends ChangeNotifier {
  static const _logTag = 'CurrencyProvider';

  /// Код валюты (RUB/BYN/KZT).
  String currency = 'RUB';
  bool _isLoaded = false;
  double _rate = 1;

  /// Курс загружен.
  bool get isLoaded => _isLoaded;

  /// Курс к RUB.
  double get rate => _rate;

  /// Символ валюты.
  String get symbol {
    switch (currency) {
      case 'RUB':
        return '₽';
      case 'BYN':
        return '\u{E901}';
      case 'KZT':
        return '₸';
      default:
        return '₽';
    }
  }

  /// Шрифт для символа (BYN — NBRB).
  String? get fontFamily => currency == 'BYN' ? 'NBRB' : null;

  /// Размер символа.
  double get symbolFontSize => currency == 'BYN' ? 22.0 : 16.0;

  /// Инициализация (prefs + курс).
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    if (currency == 'RUB' && prefs.getString('currency') != null) {
      currency = prefs.getString('currency')!;
    }
    await _loadRate();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _loadRate() async {
    final result = await ApiService.get(
      '/api/currency/rates',
      forceRefresh: true,
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadRate failed: ${result.errorOrNull?.message}',
      );
      _rate = 1.0;
      return;
    }

    final rates =
        (result.valueOrNull?['data'] as Map<String, dynamic>?)?['rates'];
    if (rates is! Map) {
      _rate = 1.0;
      return;
    }

    final rateData = rates[currency];
    if (rateData is Map && rateData['rate'] is num) {
      _rate = (rateData['rate'] as num).toDouble();
    } else {
      _rate = 1.0;
    }
  }

  /// Установить валюту (API + prefs).
  Future<void> setCurrency(String newCurrency) async {
    if (currency == newCurrency) return;
    currency = newCurrency;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', newCurrency);

    final result = await CurrencyService.setCurrency(currency);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'setCurrency($currency) failed: ${result.errorOrNull?.message}',
      );
    }

    await _loadRate();
    _isLoaded = true;
    notifyListeners();
  }

  /// Конвертация из рублей в текущую валюту.
  double convert(double rubAmount) {
    if (currency == 'RUB') return rubAmount;
    if (_rate <= 0) return rubAmount;
    return rubAmount / _rate;
  }

  /// Форматирование сконвертированной суммы.
  String formatConverted(double rubAmount) {
    final value = convert(rubAmount);
    if (value <= 0) return '0';
    if (value == value.roundToDouble()) return '${value.toInt()}';
    return value.toStringAsFixed(2);
  }
}
