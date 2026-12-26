import 'dart:io';

import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/product/fullscreen_media_viewer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';

FullscreenMediaItem _item({
  String mediaUrl = 'https://example.com/photo.jpg',
  bool isVideo = false,
  String userName = 'Иван',
  String? comment = 'Отличный товар',
  int rating = 5,
  double? productPrice,
  double? productSalePrice,
  double? productCardPrice,
}) => FullscreenMediaItem(
  mediaUrl: mediaUrl,
  isVideo: isVideo,
  userName: userName,
  comment: comment,
  rating: rating,
  productPrice: productPrice,
  productSalePrice: productSalePrice,
  productCardPrice: productCardPrice,
);

Widget _wrap(List<FullscreenMediaItem> items, {int initialIndex = 0}) =>
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
      child: pumpApp(
        FullscreenMediaViewer(items: items, initialIndex: initialIndex),
      ),
    );

void main() {
  HttpOverrides.global = FakeHttpOverrides();

  testWidgets('рендер: заголовок, имя, комментарий, кнопки', (tester) async {
    await tester.pumpWidget(_wrap([_item(productPrice: 500)]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Отзыв 1 из 1'), findsOneWidget);
    expect(find.text('Иван'), findsOneWidget);
    expect(find.text('Отличный товар'), findsOneWidget);
    expect(find.text('В корзину'), findsOneWidget);
    expect(find.text('Купить сейчас'), findsOneWidget);
  });

  testWidgets('userName пустой -> аватар «?»', (tester) async {
    await tester.pumpWidget(_wrap([_item(userName: '')]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('comment null -> нет комментария', (tester) async {
    await tester.pumpWidget(_wrap([_item(comment: null)]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Отличный товар'), findsNothing);
  });

  testWidgets('rating 3 -> 3 звезды + 2 контура', (tester) async {
    await tester.pumpWidget(_wrap([_item(rating: 3)]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_border), findsNWidgets(2));
  });

  testWidgets('salePrice < price -> sale + old', (tester) async {
    await tester.pumpWidget(
      _wrap([_item(productPrice: 500, productSalePrice: 400)]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('400'), findsWidgets);
    expect(find.textContaining('500'), findsWidgets);
  });

  testWidgets('cardPrice < price -> card + old', (tester) async {
    await tester.pumpWidget(
      _wrap([_item(productPrice: 500, productCardPrice: 350)]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('350'), findsWidgets);
    expect(find.textContaining('500'), findsWidgets);
  });

  testWidgets('без цен -> «Цена по запросу»', (tester) async {
    await tester.pumpWidget(_wrap([_item()]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Цена по запросу'), findsOneWidget);
  });

  testWidgets('два элемента -> заголовок «1 из 2», свайп вверх -> «2 из 2»', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap([_item(), _item(userName: 'Пётр')]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Отзыв 1 из 2'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(0, -600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Отзыв 2 из 2'), findsOneWidget);
    expect(find.text('Пётр'), findsOneWidget);
  });
}
