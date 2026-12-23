// lib/screens/catalog/brand_filter_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Полноэкранный выбор бренда (как WB): поиск + список в одну колонку.
/// Бренды — из CatalogProvider (уже загружены).
class BrandFilterScreen extends StatefulWidget {
  /// Создаёт [BrandFilterScreen].
  const BrandFilterScreen({
    super.key,
    this.selected,
    this.categoryId,
    this.priceFrom,
    this.priceTo,
    this.stock,
    this.q,
  });

  /// Выбранный бренд (null = все).
  final String? selected;

  /// ID категории (для фильтра брендов).
  final int? categoryId;

  /// Цена от.
  final double? priceFrom;

  /// Цена до.
  final double? priceTo;

  /// Наличие.
  final String? stock;

  /// Поисковый запрос.
  final String? q;

  @override
  State<BrandFilterScreen> createState() => _BrandFilterScreenState();
}

class _BrandFilterScreenState extends State<BrandFilterScreen> {
  String? _selected;
  String _query = '';
  late Future<List<Brand>> _future;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
    _future =
        FiltersService.brands(
          categoryId: widget.categoryId,
          priceFrom: widget.priceFrom,
          priceTo: widget.priceTo,
          stock: widget.stock,
          q: widget.q,
        ).then(
          (list) => list
              .map(
                (m) => Brand(
                  name: (m['name'] ?? '').toString(),
                  logoUrl: m['logo_url']?.toString(),
                  initials: (m['initials'] ?? '').toString(),
                ),
              )
              .toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Brand>>(
      future: _future,
      builder: (context, snap) {
        final all = snap.data ?? [];
        final brands = _query.isEmpty
            ? all
            : all
                  .where(
                    (b) => b.name.toLowerCase().contains(_query.toLowerCase()),
                  )
                  .toList();
        return _buildScaffold(context, brands, snap.connectionState);
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    List<Brand> brands,
    ConnectionState state,
  ) {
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
          'Бренд',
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
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Поиск бренда...',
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
            child: state == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : brands.isEmpty
                ? Center(
                    child: Text(
                      'Бренды не найдены',
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = null),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: _selected == null
                                    ? context.colors.brandLight
                                    : context.colors.surfaceAlt,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _selected == null
                                      ? context.colors.brand
                                      : Colors.transparent,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Все бренды',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _selected == null
                                            ? context.colors.brand
                                            : context.colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  if (_selected == null)
                                    Icon(
                                      Icons.check,
                                      size: 18,
                                      color: context.colors.brand,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ...brands.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _brandRow(
                              b,
                              _selected == b.name,
                              () => setState(() => _selected = b.name),
                            ),
                          ),
                        ),
                      ],
                    ),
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
                    onPressed: () => setState(() => _selected = null),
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
                      // ignore: см. правило в RULES.md (осознанно)
                      // ignore: avoid_print
                      print('DEBUG BrandFilterScreen pop _selected=$_selected');
                      Navigator.pop(context, _selected ?? '');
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

  Widget _brandRow(Brand brand, bool isSelected, VoidCallback onTap) {
    final logoUrl = brand.logoUrl ?? '';
    return GestureDetector(
      onTap: onTap,
      // Ozon-fix: Container с Image/Text не всегда hitTest (deferToChild).
      // Тап «сквозь» — _selected не ставился, pop(''), бренд = null.
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.brandLight
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? context.colors.brand : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: logoUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ImageLoader(
                        imageUrl: logoUrl,
                        width: 40,
                        height: 40,
                        borderRadius: 10,
                        errorIcon: Icons.business,
                        errorIconSize: 18,
                      ),
                    )
                  : Center(
                      child: Text(
                        brand.initials.isNotEmpty
                            ? brand.initials
                            : brand.name
                                  .substring(0, brand.name.length >= 2 ? 2 : 1)
                                  .toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                brand.name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textSecondary,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check, size: 18, color: context.colors.brand),
          ],
        ),
      ),
    );
  }
}
