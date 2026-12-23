import 'package:beauty_rosha/screens/profile/widgets/order_payment_option.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('title + subtitle + тап вызывает onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      pumpApp(
        OrderPaymentOption(
          iconPath: 'assets/icons/card.svg',
          title: 'Картой',
          subtitle: 'Онлайн',
          onTap: () => tapped = true,
        ),
      ),
    );

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('Онлайн'), findsOneWidget);
    await tester.tap(find.text('Картой'));
    expect(tapped, isTrue);
  });

  testWidgets('png-иконка -> Image.asset', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderPaymentOption(
          iconPath: 'assets/images/CDEKLogo.png',
          title: 'Картой',
          subtitle: 'Онлайн',
          onTap: () {},
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
  });
}
