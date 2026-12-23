import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_point_popup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../helpers/pump_app.dart';

PickupPoint _point({
  String name = 'ПВЗ Тест',
  String address = 'ул. Тестовая, 1',
  bool isFree = false,
  double deliveryCost = 250,
  String deliveryDays = '2',
}) => PickupPoint(
  id: '1',
  pointId: 'p1',
  name: name,
  address: address,
  provider: 'yandex',
  lat: 53.23,
  lng: 34.32,
  deliveryCost: deliveryCost,
  originalCost: deliveryCost,
  deliveryDays: deliveryDays,
  isFree: isFree,
);

const _meta = ProviderMeta(
  name: 'Яндекс',
  color: Color(0xFFFC3F1D),
  logoAsset: 'assets/images/YandexLogo.png',
);

Widget _wrap({
  required PickupPoint point,
  required VoidCallback onConfirm,
  required VoidCallback onClose,
}) => ChangeNotifierProvider<CurrencyProvider>.value(
  value: FakeCurrency('RUB', 1),
  child: pumpApp(
    PickupPointPopup(
      point: point,
      meta: _meta,
      onConfirm: onConfirm,
      onClose: onClose,
    ),
  ),
);

void main() {
  testWidgets('1. рендер: name + address', (tester) async {
    await tester.pumpWidget(
      _wrap(point: _point(), onConfirm: () {}, onClose: () {}),
    );
    await tester.pump();
    expect(find.text('ПВЗ Тест'), findsOneWidget);
    expect(find.text('ул. Тестовая, 1'), findsOneWidget);
  });

  testWidgets('2. «Выбрать этот пункт» -> onConfirm', (tester) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _wrap(point: _point(), onConfirm: () => confirmed++, onClose: () {}),
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Выбрать этот пункт'));
    await tester.pump();
    await tester.tap(find.text('Выбрать этот пункт'));
    await tester.pump();
    expect(confirmed, 1);
  });

  testWidgets('3. закрытие (Icons.close) -> onClose', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      _wrap(point: _point(), onConfirm: () {}, onClose: () => closed++),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(closed, 1);
  });

  testWidgets('4. isFree -> «Бесплатно»', (tester) async {
    await tester.pumpWidget(
      _wrap(
        point: _point(isFree: true, deliveryCost: 0),
        onConfirm: () {},
        onClose: () {},
      ),
    );
    await tester.pump();
    expect(find.text('Бесплатно'), findsOneWidget);
  });

  testWidgets('5. платная доставка -> цена', (tester) async {
    await tester.pumpWidget(
      _wrap(point: _point(), onConfirm: () {}, onClose: () {}),
    );
    await tester.pump();
    expect(find.textContaining('250'), findsWidgets);
  });

  testWidgets('6. срок доставки отображается', (tester) async {
    await tester.pumpWidget(
      _wrap(
        point: _point(deliveryDays: '3'),
        onConfirm: () {},
        onClose: () {},
      ),
    );
    await tester.pump();
    expect(find.text('Срок доставки'), findsOneWidget);
  });
}
