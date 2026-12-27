import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/widgets/search_suggestions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';

class _FakeSearch extends SearchProvider {
  _FakeSearch({
    this.historyValue = const [],
    this.popularValue = const [],
    this.suggestionsValue = const [],
  }) : super(autoLoad: false);

  final List<String> historyValue;
  final List<dynamic> popularValue;
  final List<dynamic> suggestionsValue;
  final List<String> performed = [];

  @override
  List<String> get history => historyValue;

  @override
  List<dynamic> get popular => popularValue;

  @override
  List<dynamic> get suggestions => suggestionsValue;

  @override
  Future<void> performSearch(String query) async {
    performed.add(query);
  }
}

class _FakeFavBrands extends FavoriteBrandsProvider {
  _FakeFavBrands({this.favoriteIds = const {}, this.loadingIds = const {}});

  final Set<int> favoriteIds;
  final Set<int> loadingIds;
  final List<int> toggled = [];

  @override
  bool isFavorite(int brandId) => favoriteIds.contains(brandId);

  @override
  bool isLoading(int brandId) => loadingIds.contains(brandId);

  @override
  Future<void> toggle(int brandId) async {
    toggled.add(brandId);
  }
}

Widget _wrap(
  _FakeSearch search, {
  _FakeFavBrands? favs,
  void Function(String url)? onOpenPage,
  VoidCallback? onApplySearch,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SearchProvider>.value(value: search),
      ChangeNotifierProvider<FavoriteBrandsProvider>.value(
        value: favs ?? _FakeFavBrands(),
      ),
    ],
    child: pumpApp(
      SearchSuggestions(
        onOpenPage: onOpenPage ?? (_) {},
        onApplySearch: onApplySearch ?? () {},
      ),
    ),
  );
}

void main() {
  testWidgets('пусто: ни «Часто ищут», ни «Подсказки»', (tester) async {
    await tester.pumpWidget(_wrap(_FakeSearch()));

    expect(find.text('Часто ищут'), findsNothing);
    expect(find.text('Подсказки'), findsNothing);
    expect(find.byType(SearchSuggestions), findsOneWidget);
  });

  testWidgets('чипы истории и популярных: рендер и тап применяет поиск', (
    tester,
  ) async {
    final search = _FakeSearch(
      historyValue: ['крем', 'маска'],
      popularValue: [
        'помада',
        {'query': 'тени'},
      ],
    );
    var applied = 0;
    await tester.pumpWidget(_wrap(search, onApplySearch: () => applied++));

    expect(find.text('Часто ищут'), findsOneWidget);
    expect(find.text('крем'), findsOneWidget);
    expect(find.text('маска'), findsOneWidget);
    expect(find.text('помада'), findsOneWidget);
    expect(find.text('тени'), findsOneWidget);

    await tester.tap(find.text('крем'));
    expect(search.performed, ['крем']);
    expect(applied, 1);

    await tester.tap(find.text('тени'));
    expect(search.performed, ['крем', 'тени']);
    expect(applied, 2);
  });

  testWidgets('история > 5 и popular > 8 обрезаются', (tester) async {
    tester.view.physicalSize = const Size(2400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final search = _FakeSearch(
      historyValue: ['h1', 'h2', 'h3', 'h4', 'h5', 'h6'],
      popularValue: ['p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8', 'p9'],
    );
    await tester.pumpWidget(_wrap(search));

    expect(find.text('h5'), findsOneWidget);
    expect(find.text('h6'), findsNothing);
    expect(find.text('p8'), findsOneWidget);
    expect(find.text('p9'), findsNothing);
  });

  testWidgets('popular: Map без query -> пустой чип, не падает', (
    tester,
  ) async {
    final search = _FakeSearch(
      popularValue: [
        {'foo': 'bar'},
      ],
    );
    await tester.pumpWidget(_wrap(search));

    expect(find.text('Часто ищут'), findsOneWidget);
    expect(find.text(''), findsOneWidget);
  });

  testWidgets('бренд: счётчики, инициалы, лайк -> toggle', (tester) async {
    final search = _FakeSearch(
      suggestionsValue: [
        {
          'text': 'Крем',
          'type': 'brand',
          'brand_id': 5,
          'count': 10,
          'in_stock_count': 3,
        },
      ],
    );
    final favs = _FakeFavBrands();
    await tester.pumpWidget(_wrap(search, favs: favs));

    expect(find.text('Подсказки'), findsOneWidget);
    expect(find.text('Крем'), findsOneWidget);
    expect(find.text('КР'), findsOneWidget);
    expect(find.text('10 товаров'), findsOneWidget);
    expect(find.text('3/10 в наличии'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));

    expect(favs.toggled, [5]);
  });

  testWidgets('бренд: избранный + loading индикатор', (tester) async {
    final search = _FakeSearch(
      suggestionsValue: [
        {'text': 'Крем', 'type': 'brand', 'brand_id': 5, 'count': 1},
      ],
    );
    final favs = _FakeFavBrands(favoriteIds: {5}, loadingIds: {5});
    await tester.pumpWidget(_wrap(search, favs: favs));

    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('1 товар'), findsOneWidget);

    // Без loading, но избранный -> заполненное сердце.
    final favs2 = _FakeFavBrands(favoriteIds: {5});
    await tester.pumpWidget(_wrap(search, favs: favs2));
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('бренд: brand_id строкой и без id, короткое/пустое имя', (
    tester,
  ) async {
    final search = _FakeSearch(
      suggestionsValue: [
        {
          'text': 'А',
          'type': 'brand',
          'brand_id': '77',
          'count': 2,
          'in_stock_count': 2,
        },
        {'text': '', 'type': 'brand', 'brand_id': 0},
        {'text': 'Б', 'type': 'brand', 'brand_id': 'abc', 'count': 5},
      ],
    );
    final favs = _FakeFavBrands();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_wrap(search, favs: favs));

    expect(find.text('А'), findsNWidgets(2));
    expect(find.text('?'), findsOneWidget);
    expect(find.text('2 товара'), findsOneWidget);
    expect(find.text('2/2 в наличии'), findsNothing);
    expect(find.text('5 товаров'), findsOneWidget);
    // Только у первого бренда есть валидный id -> одна кнопка-сердечко.
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    expect(favs.toggled, [77]);
  });

  testWidgets('page: рендер, desc и тап -> onOpenPage', (tester) async {
    final search = _FakeSearch(
      suggestionsValue: [
        {
          'text': 'Доставка',
          'type': 'page',
          'url': '/delivery',
          'desc': 'Условия доставки',
        },
        {'text': 'Без описания', 'type': 'page'},
      ],
    );
    final opened = <String>[];
    await tester.pumpWidget(_wrap(search, onOpenPage: opened.add));

    expect(find.text('Доставка'), findsOneWidget);
    expect(find.text('Условия доставки'), findsOneWidget);
    expect(find.byIcon(Icons.article_outlined), findsNWidgets(2));

    await tester.tap(find.text('Доставка'));
    expect(opened, ['/delivery']);
    expect(search.performed, isEmpty);

    await tester.tap(find.text('Без описания'));
    expect(opened, ['/delivery', '']);
  });

  testWidgets('product и default: иконки, тап применяет поиск', (tester) async {
    final search = _FakeSearch(
      suggestionsValue: [
        {'text': 'Шампунь', 'type': 'product'},
        {'text': 'Запрос'},
        'не-карта',
        {'type': 'product'},
      ],
    );
    var applied = 0;
    await tester.pumpWidget(_wrap(search, onApplySearch: () => applied++));

    expect(find.text('Шампунь'), findsOneWidget);
    expect(find.text('Запрос'), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.search), findsNWidgets(2));

    await tester.tap(find.text('Шампунь'));
    expect(search.performed, ['Шампунь']);
    expect(applied, 1);

    await tester.tap(find.text('Запрос'));
    expect(search.performed, ['Шампунь', 'Запрос']);
    expect(applied, 2);
  });
}
