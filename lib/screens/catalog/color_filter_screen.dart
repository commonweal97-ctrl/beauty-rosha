// lib/screens/catalog/color_filter_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:flutter/material.dart';

/// Полноэкранный выбор цвета (как WB): поиск + сетка + футер.
/// Цвета — с сервера (/api/filters/colors) по текущим фильтрам.
/// Экран выбора цвета (фильтр каталога).
class ColorFilterScreen extends StatefulWidget {
  /// Создаёт [ColorFilterScreen].
  const ColorFilterScreen({
    super.key,
    this.selected,
    this.brand,
    this.categoryId,
    this.priceFrom,
    this.priceTo,
    this.stock,
  });

  /// Выбранный цвет (null = все).
  final String? selected;

  /// Бренд (для фильтра цветов).
  final String? brand;

  /// ID категории.
  final int? categoryId;

  /// Цена от.
  final double? priceFrom;

  /// Цена до.
  final double? priceTo;

  /// Наличие.
  final String? stock;

  @override
  State<ColorFilterScreen> createState() => _ColorFilterScreenState();
}

class _ColorFilterScreenState extends State<ColorFilterScreen> {
  String? _selected;
  String _query = '';
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
    _future = FiltersService.colors(
      brand: widget.brand,
      categoryId: widget.categoryId,
      priceFrom: widget.priceFrom,
      priceTo: widget.priceTo,
      stock: widget.stock,
    );
  }

  Color _hexColor(String hex) {
    try {
      var h = hex.replaceAll('#', '');
      if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
      return Color(int.parse('FF$h', radix: 16));
    } on Exception catch (_) {
      return Colors.grey;
    }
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
          'Цвет',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Поиск цвета...',
                  hintStyle: TextStyle(
                    color: context.colors.textDisabled,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: context.colors.textDisabled,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snap.data ?? [];
                final colors = _query.isEmpty
                    ? all
                    : all
                          .where(
                            (c) => (c['name'] ?? '')
                                .toString()
                                .toLowerCase()
                                .contains(_query),
                          )
                          .toList();
                if (colors.isEmpty) {
                  return Center(
                    child: Text(
                      'Цвета не найдены',
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _chip('Все цвета', _selected == null, null, () {
                          setState(() => _selected = null);
                        }),
                      ),
                      ...colors.map((c) {
                        final name = (c['name'] ?? '').toString();
                        final hex = (c['hex'] ?? '#ccc').toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _chip(name, _selected == name, hex, () {
                            setState(() => _selected = name);
                          }),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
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
                      setState(() => _selected = null);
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
                    onPressed: () => Navigator.pop(context, _selected),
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

  Widget _chip(String name, bool isSelected, String? hex, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.brandLight
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? context.colors.brand : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            if (hex != null) ...[
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: _hexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black12),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? context.colors.brand
                    : context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
