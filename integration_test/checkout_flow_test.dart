import 'package:beauty_rosha/core/cart_cleanup.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Result<Map<String, dynamic>>> _okAdd(
  int pid, {
  int quantity = 1,
}) async => const Result.success(<String, dynamic>{});

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('clearCartAfterPayment: 2 items -> removeMultiple([1, 2])', (
    tester,
  ) async {
    final removed = <List<int>>[];
    final cart = CartProvider(
      addToCartFn: _okAdd,
      removeMultipleFn: (ids) async {
        removed.add(List<int>.from(ids));
        return const Result.success(<String, dynamic>{});
      },
    );
    // ignore: cascade_invocations — cascade в setup читаемее (правило 123)
    cart
      ..addItem(1, 1)
      ..addItem(2, 1);
    await tester.pumpAndSettle();

    expect(cart.items.keys.toSet(), {1, 2});

    await clearCartAfterPayment(cart);
    await tester.pumpAndSettle();

    expect(removed.length, 1);
    expect(removed.first.toSet(), {1, 2});
  });

  testWidgets('clearCartAfterPayment: empty cart -> seam NOT called', (
    tester,
  ) async {
    var calls = 0;
    final cart = CartProvider(
      addToCartFn: _okAdd,
      removeMultipleFn: (ids) async {
        calls++;
        return const Result.success(<String, dynamic>{});
      },
    );

    await clearCartAfterPayment(cart);
    await tester.pumpAndSettle();

    expect(calls, 0);
  });
}
