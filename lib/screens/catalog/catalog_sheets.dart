// lib/screens/catalog/catalog_sheets.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/models/filter_result.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/filter_screen.dart';
import 'package:beauty_rosha/screens/catalog/widgets/brand_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/category_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/color_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/price_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/sort_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/stock_sheet.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Тип колбэка применения фильтров каталога.
typedef CatalogFilterCallback =
    void Function({
      String? color,
      String? stock,
      String? brand,
      String? priceFrom,
      String? priceTo,
    });

const _logTag = 'CatalogScreen';

/// Применяет фильтр к поиску или каталогу.
void applyCatalogFilter(
  BuildContext context, {
  required VoidCallback onResetAlso,
  required VoidCallback onScrollToTop,
  String? color,
  String? stock,
  String? brand,
  String? priceFrom,
  String? priceTo,
}) {
  final search = context.read<SearchProvider>();
  if (search.isSearching) {
    search.applyFilters(
      color: color,
      stock: stock,
      brand: brand,
      priceFrom: priceFrom,
      priceTo: priceTo,
    );
  } else {
    final catalog = context.read<CatalogProvider>();
    if (color != null) catalog.setColor(color);
    if (stock != null) catalog.setStock(stock);
    if (brand != null) catalog.setBrand(brand);
    if (priceFrom != null || priceTo != null) {
      catalog.setPriceRange(
        priceFrom != null && priceFrom.isNotEmpty
            ? double.tryParse(priceFrom)
            : null,
        priceTo != null && priceTo.isNotEmpty ? double.tryParse(priceTo) : null,
      );
    }
    onResetAlso();
    onScrollToTop();
    catalog.loadProducts(context, refresh: true);
  }
}

/// Открывает шит выбора сортировки.
void showCatalogSortSheet(
  BuildContext context, {
  required VoidCallback onResetAlso,
  required VoidCallback onScrollToTop,
}) {
  final catalog = context.read<CatalogProvider>();
  unawaited(
    SortSheet.show(
      context,
      currentSort: catalog.sort,
      onSelect: (key) {
        final search = context.read<SearchProvider>();
        if (search.isSearching) {
          search.setSort(key);
        } else {
          catalog.setSort(key);
          onResetAlso();
          onScrollToTop();
          catalog.loadProducts(context, refresh: true);
        }
      },
    ),
  );
}

/// Открывает шит выбора цены.
void showCatalogPriceSheet(
  BuildContext context, {
  required CatalogFilterCallback onApplyFilter,
}) {
  final catalog = context.read<CatalogProvider>();
  PriceSheet.show(
    context,
    priceFrom: catalog.priceFrom,
    priceTo: catalog.priceTo,
    hasActive: catalog.priceFrom != null || catalog.priceTo != null,
    hintMinRub: catalog.minPrice,
    hintMaxRub: catalog.maxPrice,
    onApply: (from, to) {
      onApplyFilter(priceFrom: from?.toString(), priceTo: to?.toString());
    },
  );
}

/// Открывает шит выбора цвета.
void showCatalogColorSheet(
  BuildContext context, {
  required CatalogFilterCallback onApplyFilter,
}) {
  final catalog = context.read<CatalogProvider>();
  ColorSheet.show(
    context,
    future: _loadColorsForSheet(context, catalog),
    selected: catalog.color,
    onSelect: (color) {
      if (color == null) {
        onApplyFilter();
      } else {
        onApplyFilter(color: color);
      }
    },
  );
}

Future<List<Map<String, dynamic>>> _loadColorsForSheet(
  BuildContext context,
  CatalogProvider catalog,
) async {
  final search = context.read<SearchProvider>();
  if (search.isSearching) {
    return FiltersService.colors(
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
  }
  return FiltersService.colors(
    brand: catalog.brand,
    categoryId: catalog.categoryId,
    priceFrom: catalog.priceFrom,
    priceTo: catalog.priceTo,
    stock: catalog.stock,
  );
}

/// Открывает шит выбора бренда.
Future<void> showCatalogBrandSheet(
  BuildContext context, {
  required VoidCallback onResetAlso,
  required VoidCallback onScrollToTop,
}) async {
  final catalog = context.read<CatalogProvider>();
  final search = context.read<SearchProvider>();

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

  await BrandSheet.show(
    context,
    brands: brands,
    selectedBrand: catalog.brand,
    onSelect: (brand) {
      catalog.setBrand(brand);
      onResetAlso();
      onScrollToTop();
      catalog.loadProducts(context, refresh: true);
    },
  );
}

/// Открывает шит выбора наличия.
void showCatalogStockSheet(
  BuildContext context, {
  required CatalogFilterCallback onApplyFilter,
}) {
  final catalog = context.read<CatalogProvider>();
  final search = context.read<SearchProvider>();
  final currentStock = search.isSearching ? search.stock : catalog.stock;
  unawaited(
    StockSheet.show(
      context,
      currentStock: currentStock,
      onSelect: (value) => onApplyFilter(stock: value),
    ),
  );
}

/// Открывает шит выбора категории.
Future<void> showCatalogCategorySheet(
  BuildContext context, {
  required VoidCallback onResetAlso,
  required VoidCallback onScrollToTop,
}) async {
  final catalog = context.read<CatalogProvider>();
  if (catalog.categories.isEmpty) {
    await catalog.loadCategories();
  }
  if (!context.mounted) return;

  var filteredCategories = catalog.categories;
  if (catalog.brand != null && catalog.brand!.isNotEmpty) {
    final result = await ApiService.get(
      '/api/categories',
      queryParams: {'brand': catalog.brand},
    );

    if (!context.mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCategories(brand) failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is List) {
        filteredCategories = data
            .whereType<Map<String, dynamic>>()
            .map(Category.fromJson)
            .toList();
      }
    }
  }

  unawaited(
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => CategorySheetContent(
        currentCategoryId: catalog.categoryId,
        allCategories: filteredCategories,
        onSelect: (categoryId) {
          Navigator.pop(ctx);
          catalog.setCategory(categoryId);
          onResetAlso();
          onScrollToTop();
          catalog.loadProducts(context, refresh: true);
        },
      ),
    ),
  );
}

/// Открывает полноэкранный экран фильтров.
Future<void> showCatalogFiltersSheet(
  BuildContext context, {
  required VoidCallback onResetAlso,
  required VoidCallback onScrollToTop,
}) async {
  final catalog = context.read<CatalogProvider>();
  // Ozon-fix: FilterScreen возвращает FilterResult
  // (свой локальный state), CatalogScreen применяет
  // к СВОЕМУ (shell) catalog → loadProducts (API с фильтрами).
  final result = await MainShell.push<FilterResult?>(
    context,
    FilterScreen(
      categoryId: catalog.categoryId,
      brand: catalog.brand,
      priceFrom: catalog.priceFrom,
      priceTo: catalog.priceTo,
      stock: catalog.stock,
      minPrice: catalog.minPrice,
      maxPrice: catalog.maxPrice,
    ),
    fullscreen: true,
  );

  if (result == null) return; // закрыли без «Применить»
  if (!context.mounted) return; // async gap: виджет мог быть размонтирован

  // Применяем результат к shell catalog.
  // Ozon-fix: categoryId — контекст экрана, НЕ фильтр. Не трогаем.
  if (result.brand != catalog.brand) {
    catalog.setBrand(result.brand);
  }
  if (result.collection != catalog.collection) {
    catalog.setCollection(result.collection);
  }
  if (result.color != catalog.color) {
    catalog.setColor(result.color);
  }
  if (result.stock != null && result.stock != catalog.stock) {
    catalog.setStock(result.stock!);
  }
  // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB,
  // единый механизм CurrencyHelper::convertToRub, price_in=user).
  if (result.priceFrom != catalog.priceFrom ||
      result.priceTo != catalog.priceTo) {
    catalog.setPriceRange(result.priceFrom, result.priceTo);
  }

  // Загружаем товары с новыми фильтрами (API /api/products?brand=...&category_id=...).
  unawaited(catalog.loadProducts(context, refresh: true));

  // UI: сброс «показать ещё» и скролл вверх.
  onResetAlso();
  onScrollToTop();
}
