import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
// lib/widgets/search_suggestions.dart
//
// SearchSuggestions — список подсказок (Ozon-уровень).
//
// Используется в CatalogScreen (при фокусе на SearchBar).
// Данные — SearchProvider (suggestions, history, popular).
// Тап:
//  - brand → CatalogScreen(initialBrand: text)
//  - page → _openPageSuggestion(url)
//  - query/product → SearchProvider.performSearch(text)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Подсказки поиска (история, популярные, бренды).
class SearchSuggestions extends StatelessWidget {
  /// Создаёт подсказки.
  const SearchSuggestions({
    required this.onOpenPage,
    required this.onApplySearch,
    super.key,
  });

  /// Открыть страницу.
  final void Function(String url) onOpenPage;

  /// Применить поиск.
  final VoidCallback onApplySearch;

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 100),
      children: [
        if (search.popular.isNotEmpty || search.history.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Часто ищут',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ...search.history
                          .take(5)
                          .map(
                            (q) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildChip(
                                context,
                                q,
                                search,
                                isHistory: true,
                              ),
                            ),
                          ),
                      ...search.popular
                          .take(8)
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildChip(
                                context,
                                p is String
                                    ? p
                                    : asString(asMap(p)?['query']) ?? '',
                                search,
                                isPopular: true,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (search.suggestions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Подсказки',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.colors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Consumer<FavoriteBrandsProvider>(
            builder: (context, favProvider, _) {
              return Column(
                children: search.suggestions
                    .map(
                      (s) =>
                          _buildSuggestionItem(context, s, favProvider, search),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildChip(
    BuildContext context,
    String label,
    SearchProvider search, {
    bool isHistory = false,
    bool isPopular = false,
  }) {
    return GestureDetector(
      onTap: () {
        HapticService.selection();
        FocusScope.of(context).unfocus(); // Ozon-fix: убрать фокус
        search.performSearch(label);
        onApplySearch();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isPopular
              ? context.colors.warning.withValues(alpha: 0.15)
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPopular ? context.colors.warning : context.colors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 13, color: context.colors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildSuggestionItem(
    BuildContext context,
    dynamic sRaw,
    FavoriteBrandsProvider favProvider,
    SearchProvider search,
  ) {
    final s = asMap(sRaw) ?? const <String, dynamic>{};
    final text = asString(s['text']) ?? '';
    final type = asString(s['type']) ?? '';
    final logo = asString(s['logo']) ?? '';
    int? brandId;
    final rawBrandId = s['brand_id'];
    if (rawBrandId is int && rawBrandId > 0) {
      brandId = rawBrandId;
    } else if (rawBrandId is String) {
      final parsed = int.tryParse(rawBrandId);
      if (parsed != null && parsed > 0) brandId = parsed;
    }
    final count = s['count'] is int ? s['count'] as int : null;
    final inStockCount = s['in_stock_count'] is int
        ? s['in_stock_count'] as int
        : null;
    final isFavorite = brandId != null && favProvider.isFavorite(brandId);

    if (type == 'brand') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CatalogScreen(initialBrand: text),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: logo.isNotEmpty
                      ? ImageLoader(
                          imageUrl: logo,
                          width: 42,
                          height: 42,
                          borderRadius: 8,
                          errorIcon: Icons.business,
                          errorIconSize: 16,
                        )
                      : Center(
                          child: Text(
                            text.isNotEmpty
                                ? text
                                      .substring(0, min(2, text.length))
                                      .toUpperCase()
                                : '?',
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      if (count != null) ...[
                        Text(
                          '$count ${_pluralItems(count)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textMuted,
                          ),
                        ),
                        if (inStockCount != null && inStockCount < count)
                          Text(
                            '$inStockCount/$count в наличии',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colors.success,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                if (brandId != null)
                  GestureDetector(
                    onTap: () => favProvider.toggle(brandId!),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isFavorite
                            ? context.colors.brandLight
                            : context.colors.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: favProvider.isLoading(brandId)
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.colors.brand,
                              ),
                            )
                          : Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 18,
                              color: isFavorite
                                  ? context.colors.brand
                                  : context.colors.textDisabled,
                            ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: context.colors.textDisabled,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (type == 'page') {
      final url = s['url']?.toString() ?? '';
      final desc = s['desc']?.toString() ?? '';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GestureDetector(
          onTap: () {
            HapticService.selection();
            onOpenPage(url);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.colors.brand.withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: context.colors.brandLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.article_outlined,
                    size: 20,
                    color: context.colors.brand,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      if (desc.isNotEmpty)
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: context.colors.textDisabled,
                ),
              ],
            ),
          ),
        ),
      );
    }

    IconData icon;
    switch (type) {
      case 'product':
        icon = Icons.inventory_2_outlined;
      default:
        icon = Icons.search;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: GestureDetector(
        onTap: () {
          FocusScope.of(
            context,
          ).unfocus(); // Ozon-fix: убрать фокус (SearchBar синхронизируется).
          search.performSearch(text);
          onApplySearch();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: context.colors.textMuted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: context.colors.textDisabled,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _pluralItems(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'товар';
    if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
      return 'товара';
    }
    return 'товаров';
  }
}
