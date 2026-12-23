// lib/screens/catalog/widgets/suggestion_item.dart
//
// Элемент подсказки поиска (бренд / страница / товар-запрос).
// Без провайдеров: состояние избранного и колбэки передаются снаружи.

import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Элемент подсказки поиска.
class SuggestionItem extends StatelessWidget {
  /// Создаёт элемент подсказки.
  const SuggestionItem({
    required this.suggestion,
    required this.isFavorite,
    required this.isFavoriteLoading,
    required this.onTapBrand,
    required this.onTapPage,
    required this.onTapQuery,
    required this.onToggleFavorite,
    super.key,
  });

  /// Данные подсказки (text, type, logo, brand_id, count, ...).
  final Map<String, dynamic> suggestion;

  /// Бренд в избранном (для type == 'brand').
  final bool isFavorite;

  /// Идёт переключение избранного.
  final bool isFavoriteLoading;

  /// Тап по бренду.
  final void Function(String brandName) onTapBrand;

  /// Тап по странице (url).
  final void Function(String url) onTapPage;

  /// Тап по запросу/товару (text).
  final void Function(String text) onTapQuery;

  /// Переключение избранного бренда.
  final void Function(int brandId) onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final text = asString(suggestion['text']) ?? '';
    final type = asString(suggestion['type']) ?? '';
    final logo = asString(suggestion['logo']) ?? '';
    int? brandId;
    final rawBrandId = suggestion['brand_id'];
    if (rawBrandId is int && rawBrandId > 0) {
      brandId = rawBrandId;
    } else if (rawBrandId is String) {
      final parsed = int.tryParse(rawBrandId);
      if (parsed != null && parsed > 0) brandId = parsed;
    }
    final count = asInt(suggestion['count']);
    final inStockCount = asInt(suggestion['in_stock_count']);

    if (type == 'brand') {
      return _BrandSuggestion(
        text: text,
        logo: logo,
        count: count,
        inStockCount: inStockCount,
        brandId: brandId,
        isFavorite: isFavorite,
        isFavoriteLoading: isFavoriteLoading,
        onTap: () => onTapBrand(text),
        onToggleFavorite: onToggleFavorite,
      );
    }
    if (type == 'page') {
      final url = suggestion['url']?.toString() ?? '';
      final desc = suggestion['desc']?.toString() ?? '';
      return _PageSuggestion(
        text: text,
        desc: desc,
        onTap: () => onTapPage(url),
      );
    }

    final icon = type == 'product' ? Icons.inventory_2_outlined : Icons.search;
    return _QuerySuggestion(
      text: text,
      icon: icon,
      onTap: () => onTapQuery(text),
    );
  }
}

class _BrandSuggestion extends StatelessWidget {
  const _BrandSuggestion({
    required this.text,
    required this.logo,
    required this.count,
    required this.inStockCount,
    required this.brandId,
    required this.isFavorite,
    required this.isFavoriteLoading,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final String text;
  final String logo;
  final int? count;
  final int? inStockCount;
  final int? brandId;
  final bool isFavorite;
  final bool isFavoriteLoading;
  final VoidCallback onTap;
  final void Function(int brandId) onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: GestureDetector(
        onTap: onTap,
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
                        '$count ${itemsWord(count!)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.textMuted,
                        ),
                      ),
                      if (inStockCount != null && inStockCount! < count!)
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
                  onTap: () => onToggleFavorite(brandId!),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isFavorite
                          ? context.colors.brandLight
                          : context.colors.surfaceAlt,
                      shape: BoxShape.circle,
                    ),
                    child: isFavoriteLoading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.colors.brand,
                            ),
                          )
                        : Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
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
}

class _PageSuggestion extends StatelessWidget {
  const _PageSuggestion({
    required this.text,
    required this.desc,
    required this.onTap,
  });

  final String text;
  final String desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: GestureDetector(
        onTap: onTap,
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
}

class _QuerySuggestion extends StatelessWidget {
  const _QuerySuggestion({
    required this.text,
    required this.icon,
    required this.onTap,
  });

  final String text;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: GestureDetector(
        onTap: onTap,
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
}
