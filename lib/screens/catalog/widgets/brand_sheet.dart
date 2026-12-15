// lib/screens/catalog/widgets/brand_sheet.dart
//
// Нижний лист выбора бренда (вынесен из catalog_screen).

import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Нижний лист выбора бренда.
class BrandSheet {
  /// Показывает лист выбора бренда.
  ///
  /// [onResetAlso] — сброс «показать ещё», [onScrollTop] — скролл вверх.
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onResetAlso,
    required VoidCallback onScrollTop,
  }) async {
    final catalog = context.read<CatalogProvider>();
    final search = context.read<SearchProvider>();
    final searchController = TextEditingController();

    // Ozon-fix: в режиме поиска — бренды из выборки
    // (FiltersService.brands с q).
    List<Brand> brands;
    if (search.isSearching) {
      final list = await FiltersService.brands(
        q: search.query,
        brand: search.brand,
        priceFrom: search.priceFrom != null && search.priceFrom!.isNotEmpty
            ? double.tryParse(search.priceFrom!)
            : null,
        priceTo: search.priceTo != null && search.priceTo!.isNotEmpty
            ? double.tryParse(search.priceTo!)
            : null,
        stock: search.stock,
      );
      brands = list.map((m) {
        final name = (m['name'] ?? '').toString();
        return Brand(
          id: (m['id'] ?? 0) as int?,
          name: name,
          logoUrl: (m['logo_url'] ?? '').toString(),
          initials: (m['initials'] ?? '').toString().isNotEmpty
              ? (m['initials'] ?? '').toString()
              : (name.isNotEmpty
                    ? name
                          .substring(0, name.length < 2 ? name.length : 2)
                          .toUpperCase()
                    : '?'),
        );
      }).toList();
    } else {
      brands = catalog.brandsList;
    }
    if (!context.mounted) return;
    // Ozon-fix: query — ВНЕ StatefulBuilder,
    // иначе setSheetState сбрасывает поиск.
    var query = '';

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filteredBrands = query.isEmpty
                ? List<Brand>.from(brands)
                : brands
                      .where(
                        (b) =>
                            b.name.toLowerCase().contains(query.toLowerCase()),
                      )
                      .toList();
            return GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: ColoredBox(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: () {},
                  child: DraggableScrollableSheet(
                    initialChildSize: 0.7,
                    minChildSize: 0.4,
                    maxChildSize: 0.95,
                    builder: (ctx, scrollController) => Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                            child: Column(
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
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Бренд',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: context.colors.surfaceAlt,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: TextField(
                                    controller: searchController,
                                    onChanged: (val) => setSheetState(() {
                                      query = val;
                                    }),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                          Expanded(
                            child: filteredBrands.isEmpty
                                ? Center(
                                    child: Text(
                                      'Бренды не найдены',
                                      style: TextStyle(
                                        color: context.colors.textMuted,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    controller: scrollController,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    itemCount: filteredBrands.length + 1,
                                    itemBuilder: (_, i) {
                                      if (i == 0) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: ListTile(
                                              leading: Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  color: catalog.brand == null
                                                      ? context.colors.brand
                                                      : context
                                                            .colors
                                                            .surfaceAlt,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  Icons.grid_view,
                                                  size: 20,
                                                  color: catalog.brand == null
                                                      ? Colors.white
                                                      : context
                                                            .colors
                                                            .textMuted,
                                                ),
                                              ),
                                              title: Text(
                                                'Все бренды',
                                                style: TextStyle(
                                                  fontWeight:
                                                      catalog.brand == null
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              trailing: catalog.brand == null
                                                  ? Icon(
                                                      Icons.check,
                                                      color:
                                                          context.colors.brand,
                                                    )
                                                  : null,
                                              onTap: () {
                                                Navigator.pop(ctx);
                                                catalog.setBrand(null);
                                                onResetAlso();
                                                onScrollTop();
                                                catalog.loadProducts(
                                                  context,
                                                  refresh: true,
                                                );
                                              },
                                            ),
                                          ),
                                        );
                                      }
                                      final brand = filteredBrands[i - 1];
                                      final isSelected =
                                          catalog.brand == brand.name;
                                      return Material(
                                        color: Colors.transparent,
                                        child: ListTile(
                                          leading: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: context.colors.surface,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Center(
                                              child:
                                                  brand.logoUrl != null &&
                                                      brand.logoUrl!.isNotEmpty
                                                  ? ImageLoader(
                                                      imageUrl: brand.logoUrl,
                                                      width: 32,
                                                      height: 32,
                                                      borderRadius: 8,
                                                      errorIcon: Icons.business,
                                                      errorIconSize: 12,
                                                    )
                                                  : Text(
                                                      brand.name.isNotEmpty
                                                          ? brand.name
                                                                .substring(
                                                                  0,
                                                                  min(
                                                                    2,
                                                                    brand
                                                                        .name
                                                                        .length,
                                                                  ),
                                                                )
                                                                .toUpperCase()
                                                          : '?',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: isSelected
                                                            ? context
                                                                  .colors
                                                                  .brand
                                                            : context
                                                                  .colors
                                                                  .textMuted,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          title: Text(
                                            brand.name,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? context.colors.brand
                                                  : context.colors.textPrimary,
                                            ),
                                          ),
                                          trailing: isSelected
                                              ? Icon(
                                                  Icons.check,
                                                  color: context.colors.brand,
                                                )
                                              : null,
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            catalog.setBrand(brand.name);
                                            onResetAlso();
                                            onScrollTop();
                                            catalog.loadProducts(
                                              context,
                                              refresh: true,
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
