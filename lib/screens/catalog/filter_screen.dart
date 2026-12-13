// lib/screens/catalog/filter_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/filter_result.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/catalog/brand_filter_screen.dart';
import 'package:beauty_rosha/screens/catalog/color_filter_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:flutter/material.dart';

/// Бренд.
import 'package:provider/provider.dart';

/// Полноэкранные «Все фильтры» (как WB).
/// Работает через CatalogProvider (единый для каталога и поиска).
class FilterScreen extends StatefulWidget {
  /// Экран «Все фильтры».
  const FilterScreen({
    super.key,
    this.onApplied,
    this.categoryId,

    /// Бренд.
    this.brand,

    /// Цена от.
    this.priceFrom,

    /// Цена до.
    this.priceTo,

    /// Наличие.
    this.stock,

    /// Поисковый запрос.
    this.q,

    /// Цвет.
    this.color,

    /// Мин. цена (диапазон).
    this.minPrice = 0,

    /// Макс. цена (диапазон).
    this.maxPrice = 0,
  });

  /// Колбэк после применения.
  final VoidCallback? onApplied;

  /// ID категории.
  final int? categoryId;

  /// Бренд.
  final String? brand;

  /// Цена от.
  final double? priceFrom;

  /// Цена до.
  final double? priceTo;

  /// Наличие.
  final String? stock;

  /// Поиск.
  final String? q;

  /// Цвет.
  final String? color;

  /// Ozon-fix: min/max цена (RUB) — из CatalogProvider (CatalogScreen).
  /// FilterScreen не зависит от CatalogProvider, только UI.
  final double minPrice;

  /// Макс. цена.
  final double maxPrice;

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late TextEditingController _priceFromCtrl;
  late TextEditingController _priceToCtrl;

  // Ozon-fix: локальное состояние — FilterScreen НЕ трогает CatalogProvider.
  // При «Применить» → Navigator.pop(FilterResult) → CatalogScreen применит.
  int? _categoryId;
  String? _brand;
  String? _color;
  String? _stock;
  double? _priceFrom;
  double? _priceTo;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.categoryId;
    _brand = widget.brand;
    _color = widget.color;
    _stock = widget.stock ?? 'all';
    _priceFrom = widget.priceFrom;
    _priceTo = widget.priceTo;
    _priceFromCtrl = TextEditingController(text: _priceFrom?.toString() ?? '');
    _priceToCtrl = TextEditingController(text: _priceTo?.toString() ?? '');
  }

  @override
  void dispose() {
    _priceFromCtrl.dispose();
    _priceToCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: AppBar(
        backgroundColor: context.colors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.colors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Все фильтры',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.colors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                _sectionTitle('Наличие'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      'Все',
                      _stock == 'all',
                      () => setState(() => _stock = 'all'),
                    ),
                    _chip(
                      'В наличии',
                      _stock == 'in_stock',
                      () => setState(() => _stock = 'in_stock'),
                    ),
                    _chip(
                      'Нет в наличии',
                      _stock == 'out_of_stock',
                      () => setState(() => _stock = 'out_of_stock'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _sectionTitle('Цена'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _priceField('От', _priceFromCtrl, widget.minPrice),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('—'),
                    ),
                    Expanded(
                      child: _priceField('До', _priceToCtrl, widget.maxPrice),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Цвет — переход на отдельную страницу
                InkWell(
                  onTap: () async {
                    final picked = await MainShell.push<String?>(
                      context,
                      ColorFilterScreen(
                        selected: _color,
                        brand: _brand,
                        categoryId: _categoryId,
                        priceFrom: _priceFrom,
                        priceTo: _priceTo,
                        stock: _stock,
                      ),
                      fullscreen: true,
                    );
                    if (picked != null) {
                      setState(() => _color = picked.isEmpty ? null : picked);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Цвет'),
                        Row(
                          children: [
                            if (_color != null && _color!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Text(
                                  _color!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: context.colors.brand,
                                  ),
                                ),
                              ),
                            Icon(
                              Icons.chevron_right,
                              color: context.colors.textMuted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Бренд — переход на отдельную страницу
                InkWell(
                  onTap: () async {
                    final picked = await MainShell.push<String?>(
                      context,
                      BrandFilterScreen(
                        selected: _brand,
                        categoryId: _categoryId,
                        priceFrom: _priceFrom,
                        priceTo: _priceTo,
                        stock: _stock,
                      ),
                      fullscreen: true,
                    );
                    if (picked != null) {
                      setState(() => _brand = picked.isEmpty ? null : picked);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Бренд'),
                        Row(
                          children: [
                            if (_brand != null && _brand!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Text(
                                  _brand!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: context.colors.brand,
                                  ),
                                ),
                              ),
                            Icon(
                              Icons.chevron_right,
                              color: context.colors.textMuted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          // Фиксированный футер (safe-area)
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(top: BorderSide(color: context.colors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        // Ozon-fix: категория — контекст (CatalogScreen), НЕ фильтр.
                        // «Сбросить» сбрасывает только brand/color/stock/price.
                        _brand = null;
                        _color = null;
                        _stock = 'all';
                        _priceFrom = null;
                        _priceTo = null;
                      });
                      _priceFromCtrl.text = '';
                      _priceToCtrl.text = '';
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide.none,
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
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Ozon-fix: возвращаем результат — CatalogScreen применит к СВОЕМУ catalog.
                      Navigator.pop(
                        context,
                        FilterResult(
                          categoryId: _categoryId,
                          brand: _brand,
                          color: _color,
                          stock: _stock,
                          priceFrom: _priceFrom,
                          priceTo: _priceTo,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: context.colors.textPrimary,
    ),
  );

  Widget _chip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? context.colors.brand : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : context.colors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _priceField(
    String hint,
    TextEditingController ctrl, [
    double? priceRub,
  ]) {
    return Consumer<CurrencyProvider>(
      builder: (context, currency, _) {
        final rate = currency.rate > 0 ? currency.rate : 1.0;
        final placeholder = (priceRub != null && priceRub > 0)
            ? (priceRub / rate).toStringAsFixed(0)
            : hint;
        return TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: placeholder,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14, right: 6),
              child: Text(
                currency.symbol,
                style: TextStyle(
                  fontSize: currency.fontFamily == 'NBRB' ? 22 : 16,
                  fontFamily: currency.fontFamily,
                  color: context.colors.textMuted,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(),
            filled: true,
            fillColor: context.colors.surfaceAlt,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
        );
      },
    );
  }
}
