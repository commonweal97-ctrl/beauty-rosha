import 'package:beauty_rosha/screens/checkout/payment_webview_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

Future<void> _pump(
  WidgetTester tester, {
  required String paymentUrl,
  int orderId = 1,
  String? authToken,
}) async {
  await tester.pumpWidget(
    pumpApp(
      PaymentWebViewScreen(
        paymentUrl: paymentUrl,
        orderId: orderId,
        authToken: authToken,
        baseUrl: 'https://x',
      ),
    ),
  );
  // initState -> addPostFrameCallback (300ms для Safari) — не ждём 300мс
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('1. Safari-ветка (podeli): спиннер + кнопка', (tester) async {
    await _pump(tester, paymentUrl: 'https://x/podeli/pay');
    expect(find.text('Открываем страницу оплаты...'), findsOneWidget);
    expect(find.text('Открыть страницу оплаты'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('2. Safari-ветка (yandex-pay): спиннер + кнопка', (tester) async {
    await _pump(tester, paymentUrl: 'https://x/yandex-pay');
    expect(find.text('Открываем страницу оплаты...'), findsOneWidget);
    expect(find.text('Открыть страницу оплаты'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('3. close -> CancelPaymentDialog открыт', (tester) async {
    await _pump(tester, paymentUrl: 'https://x/podeli/pay');
    // close-кнопка в AppBar
    final closeBtn = find.byIcon(Icons.close);
    expect(closeBtn, findsOneWidget);
    await tester.tap(closeBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Прервать оплату?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
