// lib/screens/catalog/widgets/catalog_search_view.dart
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/also_products_pager.dart';
import 'package:beauty_rosha/screens/catalog/widgets/catalog_search_header.dart';
import 'package:beauty_rosha/widgets/search_results.dart';
import 'package:beauty_rosha/widgets/search_suggestions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Содержимое каталога в режиме поиска.
class CatalogSearchView extends StatelessWidget {
  /// Создаёт режим поиска.
  const CatalogSearchView({
    required this.scrollController,
    required this.alsoPager,
    required this.onLoadAlso,
    required this.onPriceTap,
    required this.onBrandTap,
    required this.onStockTap,
    required this.onColorTap,
    required this.onResetTap,
    required this.hasPrice,
    required this.hadResultsBeforeFocus,
    required this.onHadResultsBeforeFocusChanged,
    required this.onSort,
    required this.onFilters,
    required this.onDeactivate,
    super.key,
  });

  /// Контроллер скролла.
  final ScrollController scrollController;

  /// Пагинация блока «Смотрите также».
  final AlsoProductsPager alsoPager;

  /// Загрузка следующей страницы «Смотрите также».
  final VoidCallback onLoadAlso;

  /// Открыть выбор цены.
  final VoidCallback onPriceTap;

  /// Открыть выбор бренда.
  final VoidCallback onBrandTap;

  /// Открыть выбор наличия.
  final VoidCallback onStockTap;

  /// Открыть выбор цвета.
  final VoidCallback onColorTap;

  /// Сбросить фильтры поиска.
  final VoidCallback onResetTap;

  /// Есть ли активный фильтр цены.
  final bool hasPrice;

  /// Были ли результаты до фокуса на поле.
  final bool hadResultsBeforeFocus;

  /// Изменение флага результатов до фокуса.
  final ValueChanged<bool> onHadResultsBeforeFocusChanged;

  /// Открыть сортировку.
  final VoidCallback onSort;

  /// Открыть фильтры.
  final VoidCallback onFilters;

  /// Выйти из режима поиска.
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();
    final isResults = search.isSearching;
    // Ozon-fix: header высота 66 (фокус) ↔ 110 (результаты, со стрелкой/иконками).
    final headerHeight = isResults
        ? 120.0
        : 66.0; // +10 (стрелка+иконки+SearchBar)
    final topPadding = MediaQuery.of(context).padding.top;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Контент — с отступом сверху (header + статус-бар).
            Padding(
              padding: EdgeInsets.only(top: topPadding + headerHeight),
              child: _buildSearchBody(context, search),
            ),
            // Кастомный header (красный, анимированный).
            CatalogSearchHeader(
              topPadding: topPadding,
              headerHeight: headerHeight,
              isResults: isResults,
              onBack: () {
                onHadResultsBeforeFocusChanged(false);
                search.resetResults();
              },
              onSort: onSort,
              onFilters: onFilters,
              onFocus: () {
                if (search.isSearching) {
                  onHadResultsBeforeFocusChanged(true);
                }
              },
              onCancel: () {
                if (hadResultsBeforeFocus) {
                  onHadResultsBeforeFocusChanged(false);
                  search.performSearch(search.query);
                } else {
                  onDeactivate();
                  search.clearSearch();
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBody(BuildContext context, SearchProvider search) {
    if (search.isSearching) {
      return SearchResults(
        scrollController: scrollController,
        alsoPager: alsoPager,
        onAlsoLoadMore: onLoadAlso,
        onPriceTap: onPriceTap,
        onBrandTap: onBrandTap,
        onStockTap: onStockTap,
        onColorTap: onColorTap,
        onResetTap: onResetTap,
        hasPrice: hasPrice,
        hasBrand: search.query.isNotEmpty,
        hasStock: true,
        hasAnyFilter: search.query.isNotEmpty,
      );
    }
    return SearchSuggestions(
      onOpenPage: (url) {
        Navigator.pushNamed(context, url);
      },
      onApplySearch: () {},
    );
  }
}
