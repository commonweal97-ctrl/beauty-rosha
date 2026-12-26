// lib/screens/catalog/widgets/price_sheet.dart
//
// Нижний лист фильтра по цене (общий для catalog/search).
// Цена — в валюте пользователя (сервер конвертирует в RUB, price_in=user).

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Нижний лист фильтра по цене.
class PriceSheet {
  /// Показывает лист фильтра по цене.
  ///
  /// [priceFrom]/[priceTo] — текущие значения в валюте пользователя.
  /// [hasActive] — есть ли активный фильтр (показать «Сбросить»).
  /// [onApply] — колбэк применения (null — сброс).
  static Future<void> show(
    BuildContext context, {
    required double? priceFrom,
    required double? priceTo,
    required bool hasActive,
    required void Function(double? from, double? to) onApply,
    double? hintMinRub,
    double? hintMaxRub,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => _PriceSheetBody(
        priceFrom: priceFrom,
        priceTo: priceTo,
        hasActive: hasActive,
        onApply: onApply,
        hintMinRub: hintMinRub,
        hintMaxRub: hintMaxRub,
      ),
    );
  }
}

class _PriceSheetBody extends StatefulWidget {
  const _PriceSheetBody({
    required this.priceFrom,
    required this.priceTo,
    required this.hasActive,
    required this.onApply,
    required this.hintMinRub,
    required this.hintMaxRub,
  });

  final double? priceFrom;
  final double? priceTo;
  final bool hasActive;
  final void Function(double? from, double? to) onApply;
  final double? hintMinRub;
  final double? hintMaxRub;

  @override
  State<_PriceSheetBody> createState() => _PriceSheetBodyState();
}

class _PriceSheetBodyState extends State<_PriceSheetBody> {
  late final TextEditingController fromController;
  late final TextEditingController toController;

  @override
  void initState() {
    super.initState();
    fromController = TextEditingController(
      text: widget.priceFrom != null
          ? widget.priceFrom!.toStringAsFixed(0)
          : '',
    );
    toController = TextEditingController(
      text: widget.priceTo != null ? widget.priceTo!.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    fromController.dispose();
    toController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<CurrencyProvider>();
    final rate = currency.rate > 0 ? currency.rate : 1.0;
    final hintMin = widget.hintMinRub != null && widget.hintMinRub! > 0
        ? (widget.hintMinRub! / rate).toStringAsFixed(0)
        : 'От';
    final hintMax = widget.hintMaxRub != null && widget.hintMaxRub! > 0
        ? (widget.hintMaxRub! / rate).toStringAsFixed(0)
        : 'До';

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Цена, ${currency.symbol}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
              fontFamily: currency.fontFamily,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _priceInput(context, 'От', fromController, hintMin),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '—',
                  style: TextStyle(
                    color: context.colors.textMuted,
                    fontSize: 18,
                  ),
                ),
              ),
              Expanded(
                child: _priceInput(context, 'До', toController, hintMax),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (widget.hasActive)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onApply(null, null);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide(color: context.colors.border),
                    ),
                    child: Text(
                      'Сбросить',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (widget.hasActive) const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final from = double.tryParse(fromController.text);
                    final to = double.tryParse(toController.text);
                    Navigator.pop(context);
                    widget.onApply(from, to);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Применить',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _priceInput(
    BuildContext context,
    String label,
    TextEditingController controller,
    String hint,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: context.colors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        isDense: true,
      ),
    );
  }
}
