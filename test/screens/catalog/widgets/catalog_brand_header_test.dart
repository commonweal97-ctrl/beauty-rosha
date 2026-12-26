import 'package:beauty_rosha/screens/catalog/widgets/catalog_brand_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

String _plural(int n) => n == 1 ? 'товар' : 'товаров';

Widget _wrap({
  String brandName = 'Murena',
  int total = 12,
  int? brandId = 5,
  bool isFavorite = false,
  bool isLoadingFav = false,
  String? brandLogo,
  VoidCallback? onToggleFav,
}) => pumpApp(
  SizedBox(
    width: 360,
    child: CatalogBrandHeader(
      brandName: brandName,
      total: total,
      brandId: brandId,
      isFavorite: isFavorite,
      isLoadingFav: isLoadingFav,
      brandLogo: brandLogo,
      onToggleFav: onToggleFav ?? () {},
      pluralItems: _plural,
    ),
  ),
);

void main() {
  testWidgets('рендер: имя, количество, инициалы (без лого)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.text('Murena'), findsOneWidget);
    expect(find.text('12 товаров'), findsOneWidget);
    expect(find.text('MU'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('пустое имя -> «?»', (tester) async {
    await tester.pumpWidget(_wrap(brandName: ''));
    await tester.pump();

    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('isFavorite=true -> favorite + brandLight', (tester) async {
    await tester.pumpWidget(_wrap(isFavorite: true));
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('isLoadingFav=true -> CircularProgressIndicator', (tester) async {
    await tester.pumpWidget(_wrap(isLoadingFav: true));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('brandId=null -> кнопки избранного нет', (tester) async {
    await tester.pumpWidget(_wrap(brandId: null));
    await tester.pump();

    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(find.byIcon(Icons.favorite), findsNothing);
  });

  testWidgets('тап по избранному -> onToggleFav', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(_wrap(onToggleFav: () => tapped++));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();

    expect(tapped, 1);
  });

  testWidgets('total=1 -> «1 товар» (pluralItems)', (tester) async {
    await tester.pumpWidget(_wrap(total: 1));
    await tester.pump();

    expect(find.text('1 товар'), findsOneWidget);
  });
}
