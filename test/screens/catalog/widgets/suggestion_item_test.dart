import 'package:beauty_rosha/screens/catalog/widgets/suggestion_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Widget _wrap({
  Map<String, dynamic>? suggestion,
  bool isFavorite = false,
  bool isFavoriteLoading = false,
  void Function(String)? onTapBrand,
  void Function(String)? onTapPage,
  void Function(String)? onTapQuery,
  void Function(int)? onToggleFavorite,
}) => pumpApp(
  SizedBox(
    width: 400,
    child: SuggestionItem(
      suggestion: suggestion ?? {'text': 'Murena', 'type': 'brand'},
      isFavorite: isFavorite,
      isFavoriteLoading: isFavoriteLoading,
      onTapBrand: onTapBrand ?? (_) {},
      onTapPage: onTapPage ?? (_) {},
      onTapQuery: onTapQuery ?? (_) {},
      onToggleFavorite: onToggleFavorite ?? (_) {},
    ),
  ),
);

void main() {
  testWidgets('brand: имя, инициалы (без лого), chevron', (tester) async {
    await tester.pumpWidget(
      _wrap(suggestion: {'text': 'Murena', 'type': 'brand', 'brand_id': 5}),
    );
    await tester.pump();

    expect(find.text('Murena'), findsOneWidget);
    expect(find.text('MU'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });

  testWidgets('brand: count + itemsWord, inStockCount < count', (tester) async {
    await tester.pumpWidget(
      _wrap(
        suggestion: {
          'text': 'Murena',
          'type': 'brand',
          'count': 12,
          'in_stock_count': 5,
        },
      ),
    );
    await tester.pump();

    expect(find.text('12 товаров'), findsOneWidget);
    expect(find.text('5/12 в наличии'), findsOneWidget);
  });

  testWidgets('brand: isFavorite=true -> favorite', (tester) async {
    await tester.pumpWidget(
      _wrap(
        suggestion: {'text': 'Murena', 'type': 'brand', 'brand_id': 5},
        isFavorite: true,
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('brand: isFavoriteLoading -> CircularProgressIndicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        suggestion: {'text': 'Murena', 'type': 'brand', 'brand_id': 5},
        isFavoriteLoading: true,
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('brand: brandId null -> нет кнопки избранного', (tester) async {
    await tester.pumpWidget(
      _wrap(suggestion: {'text': 'Murena', 'type': 'brand'}),
    );
    await tester.pump();

    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('brand: тап -> onTapBrand, избранное -> onToggleFavorite', (
    tester,
  ) async {
    String? tapped;
    int? favId;
    await tester.pumpWidget(
      _wrap(
        suggestion: {'text': 'Murena', 'type': 'brand', 'brand_id': 5},
        onTapBrand: (t) => tapped = t,
        onToggleFavorite: (id) => favId = id,
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Murena'));
    await tester.pump();
    expect(tapped, 'Murena');

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(favId, 5);
  });

  testWidgets('page: text, desc, article_outlined, тап -> onTapPage(url)', (
    tester,
  ) async {
    String? url;
    await tester.pumpWidget(
      _wrap(
        suggestion: {
          'text': 'Доставка',
          'type': 'page',
          'url': '/delivery',
          'desc': 'Условия доставки',
        },
        onTapPage: (u) => url = u,
      ),
    );
    await tester.pump();

    expect(find.text('Доставка'), findsOneWidget);
    expect(find.text('Условия доставки'), findsOneWidget);
    expect(find.byIcon(Icons.article_outlined), findsOneWidget);

    await tester.tap(find.text('Доставка'));
    await tester.pump();
    expect(url, '/delivery');
  });

  testWidgets('product: inventory_2_outlined, тап -> onTapQuery(text)', (
    tester,
  ) async {
    String? q;
    await tester.pumpWidget(
      _wrap(
        suggestion: {'text': 'гель-лак', 'type': 'product'},
        onTapQuery: (t) => q = t,
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);

    await tester.tap(find.text('гель-лак'));
    await tester.pump();
    expect(q, 'гель-лак');
  });

  testWidgets('query (type пустой): search, тап -> onTapQuery(text)', (
    tester,
  ) async {
    String? q;
    await tester.pumpWidget(
      _wrap(suggestion: {'text': 'топ', 'type': ''}, onTapQuery: (t) => q = t),
    );
    await tester.pump();

    expect(find.byIcon(Icons.search), findsOneWidget);

    await tester.tap(find.text('топ'));
    await tester.pump();
    expect(q, 'топ');
  });
}
