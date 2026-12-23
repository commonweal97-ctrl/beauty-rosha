import 'package:beauty_rosha/screens/profile/widgets/order_gradient_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

const _gradient = LinearGradient(colors: [Colors.red, Colors.pink]);

void main() {
  testWidgets('текст + тап вызывает onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      pumpApp(
        OrderGradientButton(
          gradient: _gradient,
          shadowColor: Colors.red,
          onTap: () => tapped = true,
          text: 'Оплатить',
        ),
      ),
    );

    expect(find.text('Оплатить'), findsOneWidget);
    await tester.tap(find.text('Оплатить'));
    expect(tapped, isTrue);
  });

  testWidgets('иконка + child приоритетнее text', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderGradientButton(
          gradient: _gradient,
          shadowColor: Colors.red,
          onTap: () {},
          icon: Icons.check,
          text: 'Текст',
          child: const Text('Child'),
        ),
      ),
    );

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Child'), findsOneWidget);
    expect(find.text('Текст'), findsNothing);
  });
}
