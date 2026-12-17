// lib/core/bonus_rate.dart

/// Единая точка правды: «1 бонус = X <валюта>».
///
/// Immutable value-object. Приходит из бекенда (`App\Services\Bonus\BonusRate`),
/// Flutter **не** форматирует сам (Ozon-way: presentation на бекенде).
///
/// Контракт JSON (см. `BonusController::balance()` → `bonus_rate`):
/// ```json
/// { "amount": 0.04, "currency": "BYN", "decimals": 2, "symbol": "BYN",
///   "formatted": "0.04 BYN", "label": "1 бонус = 0.04 BYN",
///   "subunit_label": "4 копейки" }
/// ```
class BonusRate {
  /// Создаёт [BonusRate] (все поля из API `bonus_rate`).
  const BonusRate({
    required this.amount,
    required this.currency,
    required this.decimals,
    required this.symbol,
    required this.formatted,
    required this.label,
    this.subunitLabel,
    this.serverDisplayLabel,
  });

  /// Парсит [BonusRate] из JSON ответа API.
  factory BonusRate.fromJson(Map<String, dynamic> json) {
    return BonusRate(
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'RUB',
      decimals: (json['decimals'] as num?)?.toInt() ?? 0,
      symbol: json['symbol'] as String? ?? '₽',
      formatted: json['formatted'] as String? ?? '1 ₽',
      label: json['label'] as String? ?? '1 бонус = 1 ₽',
      subunitLabel: json['subunit_label'] as String?,
      serverDisplayLabel: json['display_label'] as String?,
    );
  }

  /// Сколько <валюты> в 1 бонусе (напр. 0.04 BYN, 1 RUB).
  final double amount;

  /// Код валюты (RUB / BYN / KZT).
  final String currency;

  /// Знаков после запятой для отображения.
  final int decimals;

  /// Символ валюты (₽ / BYN / ₸).
  final String symbol;

  /// «0.04 BYN» / «6 ₸» / «1 ₽».
  final String formatted;

  /// «1 бонус = 0.04 BYN» / «1 бонус = 6 ₸» / «1 бонус = 1 ₽».
  final String label;

  /// «4 копейки» (только BYN, amount < 1) — Ozon-way.
  /// null — использовать [formatted].
  final String? subunitLabel;

  /// SSOT: готовая строка для UI с сервера (`display_label`).
  /// BYN -> «1 бонус ≈ 4 копейки», RUB/KZT -> label.
  final String? serverDisplayLabel;

  /// Готовая строка для UI: «1 бонус ≈ 4 копейки» / «1 бонус = 1 ₽».
  /// SSOT: сервер (`display_label`) — приоритет; fallback — собрать/label.
  String get displayLabel =>
      serverDisplayLabel ??
      (subunitLabel != null ? '1 бонус ≈ $subunitLabel' : label);

  /// Сериализация в JSON (обратно [BonusRate.fromJson]).
  Map<String, dynamic> toJson() => {
    'amount': amount,
    'currency': currency,
    'decimals': decimals,
    'symbol': symbol,
    'formatted': formatted,
    'label': label,
    'subunit_label': subunitLabel,
    'display_label': serverDisplayLabel,
  };
}
