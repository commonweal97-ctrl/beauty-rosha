import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Сумма с символом валюты (конвертация RUB → BYN/KZT, NBRB-шрифт для BYN).
class OrderPriceText extends StatelessWidget {
  /// Создаёт текст суммы.
  const OrderPriceText({
    required this.price,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w600,
    this.color,
    this.prefix = '',
    this.decoration,
    super.key,
  });

  /// Сумма в RUB (orders.total всегда в RUB).
  final double price;

  /// Размер шрифта.
  final double fontSize;

  /// Насыщенность.
  final FontWeight fontWeight;

  /// Цвет (по умолчанию — из темы).
  final Color? color;

  /// Префикс перед суммой (например, «−»).
  final String prefix;

  /// Зачёркивание (для старой цены).
  final TextDecoration? decoration;

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<CurrencyProvider>();
    final isByn = currency.currency == 'BYN';
    final isKzt = currency.currency == 'KZT';
    final rate = currency.rate == 0 ? 1.0 : currency.rate;
    final converted = (isByn || isKzt) ? price / rate : price;
    final priceStr = (isByn || isKzt)
        ? converted.toStringAsFixed(2)
        : (converted == converted.roundToDouble()
              ? converted.toInt().toString()
              : converted.toStringAsFixed(2));
    final symbolFontSize = isByn ? fontSize * 1.15 : fontSize;

    return Text.rich(
      TextSpan(
        children: [
          if (prefix.isNotEmpty)
            TextSpan(
              text: prefix,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: fontWeight,
                color: color,
                decoration: decoration,
              ),
            ),
          TextSpan(
            text: priceStr,
            style: TextStyle(
              fontFamily: isByn ? 'NBRB' : null,
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: color,
              decoration: decoration,
            ),
          ),
          TextSpan(
            text: ' ${currency.symbol}',
            style: TextStyle(
              fontFamily: isByn ? 'NBRB' : null,
              fontSize: symbolFontSize,
              fontWeight: fontWeight,
              color: color,
              decoration: decoration,
            ),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      ),
    );
  }
}
