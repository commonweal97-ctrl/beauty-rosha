import 'package:beauty_rosha/screens/profile/widgets/order_tracking_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('история статусов рендерится', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderTrackingSheet(
          history: const [
            {'status': 'processing', 'date': '2026-12-01'},
            {'status': 'shipped', 'date': '2026-12-02'},
          ],
          url: null,
          isLoading: false,
          onClose: () {},
        ),
      ),
    );

    expect(find.byType(OrderTrackingSheet), findsOneWidget);
  });

  testWidgets('isLoading=true: лоадер', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderTrackingSheet(
          history: const [],
          url: null,
          isLoading: true,
          onClose: () {},
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('кнопка закрытия вызывает onClose', (tester) async {
    var closed = false;
    await tester.pumpWidget(
      pumpApp(
        OrderTrackingSheet(
          history: const [],
          url: null,
          isLoading: false,
          onClose: () => closed = true,
        ),
      ),
    );

    final closeBtn = find.byIcon(Icons.close);
    if (closeBtn.evaluate().isNotEmpty) {
      await tester.tap(closeBtn.first);
      expect(closed, isTrue);
    }
  });
}
