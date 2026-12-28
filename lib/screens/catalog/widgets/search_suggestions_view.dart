// lib/screens/catalog/widgets/search_suggestions_view.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/catalog/widgets/search_chips.dart';
import 'package:beauty_rosha/screens/catalog/widgets/suggestion_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Подсказки и история поиска.
class SearchSuggestionsView extends StatelessWidget {
  /// Создаёт список подсказок.
  const SearchSuggestionsView({
    required this.popular,
    required this.history,
    required this.suggestions,
    required this.onQueryTap,
    required this.onOpenPage,
    super.key,
  });

  /// Популярные запросы.
  final List<dynamic> popular;

  /// История запросов.
  final List<String> history;

  /// Подсказки.
  final List<Map<String, dynamic>> suggestions;

  /// Выбрать запрос.
  final ValueChanged<String> onQueryTap;

  /// Открыть внутреннюю страницу.
  final ValueChanged<String> onOpenPage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 100),
      children: [
        if (popular.isNotEmpty || history.isNotEmpty) ...[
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
                      ...history
                          .take(5)
                          .map(
                            (q) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: SearchQueryChip(
                                label: q,
                                isPopular: false,
                                onTap: () => onQueryTap(q),
                              ),
                            ),
                          ),
                      ...popular
                          .take(8)
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: SearchQueryChip(
                                label: p is String
                                    ? p
                                    : asString(asMap(p)?['query']) ?? '',
                                isPopular: true,
                                onTap: () => onQueryTap(
                                  p is String
                                      ? p
                                      : asString(asMap(p)?['query']) ?? '',
                                ),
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
        if (suggestions.isNotEmpty) ...[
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
                children: suggestions
                    .map<Widget>(
                      (Map<String, dynamic> s) => SuggestionItem(
                        suggestion: s,
                        isFavorite:
                            (asInt(s['brand_id']) ?? 0) > 0 &&
                            favProvider.isFavorite(asInt(s['brand_id']) ?? 0),
                        isFavoriteLoading:
                            (asInt(s['brand_id']) ?? 0) > 0 &&
                            favProvider.isLoading(asInt(s['brand_id']) ?? 0),
                        onTapBrand: (brand) => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => CatalogScreen(initialBrand: brand),
                          ),
                        ),
                        onTapPage: onOpenPage,
                        onTapQuery: onQueryTap,
                        onToggleFavorite: favProvider.toggle,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ],
    );
  }
}
