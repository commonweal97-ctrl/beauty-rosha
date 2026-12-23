import 'package:beauty_rosha/screens/profile/widgets/order_status_pill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('OrderStatusPill — SSOT статуса (правило 120)', () {
    testWidgets('текст/цвет с сервера (payment_failed)', (tester) async {
      await tester.pumpWidget(
        wrap(
          const OrderStatusPill(
            text: 'Не удался',
            isPaid: false,
            color: '#b45309',
            statusClass: 'cancelled',
          ),
        ),
      );

      expect(find.text('Не удался'), findsOneWidget);
      final text = tester.widget<Text>(find.text('Не удался'));
      expect(text.style?.color, const Color(0xFFb45309));
      // иконка по statusClass=cancelled
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    });

    testWidgets('paid → иконка check_circle, цвет с сервера', (tester) async {
      await tester.pumpWidget(
        wrap(
          const OrderStatusPill(
            text: 'Оплачен',
            isPaid: true,
            color: '#155724',
            statusClass: 'paid',
          ),
        ),
      );

      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      final text = tester.widget<Text>(find.text('Оплачен'));
      expect(text.style?.color, const Color(0xFF155724));
    });

    testWidgets('dark: серверный тёмный цвет осветляется, сохраняя тон', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: const Scaffold(
            body: OrderStatusPill(
              text: 'Оплачен',
              isPaid: true,
              color: '#155724',
              statusClass: 'paid',
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Оплачен'));
      expect(text.style?.color, isNot(const Color(0xFF155724)));
      expect(text.style?.color?.computeLuminance(), greaterThan(0.3));
    });

    testWidgets('без color/class — fallback по isPaid', (tester) async {
      await tester.pumpWidget(
        wrap(const OrderStatusPill(text: 'Не оплачен', isPaid: false)),
      );

      expect(find.text('Не оплачен'), findsOneWidget);
      expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
      final text = tester.widget<Text>(find.text('Не оплачен'));
      // fallback цвет (жёлтый) — старые данные
      expect(text.style?.color, const Color(0xFFF57F17));
    });
  });
}
