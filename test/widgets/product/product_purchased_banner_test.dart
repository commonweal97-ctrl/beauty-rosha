import 'package:beauty_rosha/widgets/product/product_purchased_banner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

Widget _wrap({required bool purchased, required bool alreadyRated}) => pumpApp(
  Scaffold(
    body: SizedBox(
      width: 400,
      child: ProductPurchasedBanner(
        productId: 1,
        item: const <String, dynamic>{'product_id': 1, 'name': 'P'},
        purchased: purchased,
        alreadyRated: alreadyRated,
      ),
    ),
  ),
);

void main() {
  testWidgets('purchased=false -> SizedBox (баннер скрыт)', (tester) async {
    await tester.pumpWidget(_wrap(purchased: false, alreadyRated: false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Нажмите, чтобы оценить'), findsNothing);
  });

  testWidgets('purchased=true, alreadyRated=true -> скрыт', (tester) async {
    await tester.pumpWidget(_wrap(purchased: true, alreadyRated: true));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Нажмите, чтобы оценить'), findsNothing);
  });

  testWidgets('purchased=true, alreadyRated=false -> баннер (звёзды)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(purchased: true, alreadyRated: false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Нажмите, чтобы оценить'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNWidgets(5));
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets('тап крестик -> _close -> баннер скрыт (reverse 400ms)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(purchased: true, alreadyRated: false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Нажмите, чтобы оценить'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Нажмите, чтобы оценить'), findsNothing);
  });
}
