import 'dart:async';

import 'package:beauty_rosha/widgets/common/card_activation_animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

const _prefsKey = 'card_activation_animation_seen_for';

Widget _host({required BuildContext Function(BuildContext)? onBuild}) {
  return pumpApp(
    Builder(
      builder: (context) {
        onBuild?.call(context);
        return const SizedBox(width: 400, height: 800);
      },
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('reset удаляет флаг', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, '1234');
    expect(prefs.getString(_prefsKey), '1234');

    await CardActivationAnimation.reset();

    expect(
      (await SharedPreferences.getInstance()).getString(_prefsKey),
      isNull,
    );
  });

  test('debugReset вызывает reset', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, '1234');

    await CardActivationAnimation.debugReset();

    expect(
      (await SharedPreferences.getInstance()).getString(_prefsKey),
      isNull,
    );
  });

  testWidgets('maybeShow не показывает, если уже показывали для этой карты', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{_prefsKey: '1234'});
    late BuildContext ctx;
    await tester.pumpWidget(_host(onBuild: (c) => ctx = c));
    await tester.pump();

    await CardActivationAnimation.maybeShow(
      ctx,
      cardNumber: '1234',
      cardRect: const Rect.fromLTWH(10, 10, 100, 100),
    );
    await tester.pump();

    // overlay не показан — нет иконки замка
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
  });

  testWidgets('maybeShow показывает overlay для новой карты и ставит флаг', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(_host(onBuild: (c) => ctx = c));
    await tester.pump();

    // не ждём await maybeShow (он ждёт закрытия диалога) — запускаем
    unawaited(
      CardActivationAnimation.maybeShow(
        ctx,
        cardNumber: '5678',
        cardRect: const Rect.fromLTWH(10, 10, 100, 100),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // overlay с замком появился
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    // прокручиваем всю последовательность анимации до закрытия
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();

    // overlay закрылся
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    // флаг записан
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_prefsKey), '5678');
  });

  testWidgets('maybeShow с пустым cardNumber не блокируется флагом', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{_prefsKey: ''});
    late BuildContext ctx;
    await tester.pumpWidget(_host(onBuild: (c) => ctx = c));
    await tester.pump();

    unawaited(
      CardActivationAnimation.maybeShow(
        ctx,
        cardNumber: '',
        cardRect: const Rect.fromLTWH(10, 10, 100, 100),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
  });
}
