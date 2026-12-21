import 'dart:convert';

import 'package:beauty_rosha/core/bank_deep_link.dart';
import 'package:beauty_rosha/core/payment_url_classifier.dart';
import 'package:beauty_rosha/services/payment_verifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  group('isBankDeepLink', () {
    test('СБП-домены', () {
      expect(isBankDeepLink('https://qr.nspk.ru/abc'), isTrue);
      expect(isBankDeepLink('https://sbp.nspk.ru/abc'), isTrue);
    });
    test('банковские схемы', () {
      for (final s in [
        'sberbank://pay',
        'sbp://pay',
        'tbanksbp://pay',
        'tinkoffbank://pay',
        'openbank://pay',
        'vtb://pay',
        'alfa://pay',
        'raiffeisen://pay',
        'gazprombank://pay',
        'psb://pay',
        'rshb://pay',
        'mirpay://pay',
      ]) {
        expect(isBankDeepLink(s), isTrue, reason: s);
      }
    });
    test('scheme://...bank... (не http/https)', () {
      expect(isBankDeepLink('mybank://open'), isTrue);
    });
    test('http/https — не deep link', () {
      expect(isBankDeepLink('http://bank.ru'), isFalse);
      expect(isBankDeepLink('https://bank.ru'), isFalse);
    });
    test('обычный URL — false', () {
      expect(isBankDeepLink('https://beauty-rosha.ru/cart'), isFalse);
    });
  });

  group('isPaymentSuccessUrl', () {
    test('thank-you paid=1', () {
      expect(isPaymentSuccessUrl('https://x/thank-you?paid=1'), isTrue);
    });
    test('modulbank success', () {
      expect(isPaymentSuccessUrl('https://pay.modulbank.ru/success'), isTrue);
    });
    test('transaction_id + success', () {
      expect(
        isPaymentSuccessUrl('https://x?transaction_id=1&success=1'),
        isTrue,
      );
    });
    test('profile/orders paid=', () {
      expect(isPaymentSuccessUrl('https://x/profile/orders?paid=1'), isTrue);
    });
    test('podeli-success order_id', () {
      expect(
        isPaymentSuccessUrl('https://x/podeli-success?order_id=1'),
        isTrue,
      );
    });
    test('обычный URL — false', () {
      expect(isPaymentSuccessUrl('https://x/cart'), isFalse);
    });
  });

  group('isReturnUrl', () {
    test('checkout/thank-you/podeli/modulbank/profile', () {
      expect(isReturnUrl('https://x/checkout'), isTrue);
      expect(isReturnUrl('https://x/thank-you'), isTrue);
      expect(isReturnUrl('https://x/podeli-success'), isTrue);
      expect(isReturnUrl('https://x/modulbank.ru/success'), isTrue);
      expect(isReturnUrl('https://x/profile/orders'), isTrue);
    });
    test('обычный URL — false', () {
      expect(isReturnUrl('https://x/cart'), isFalse);
    });
  });

  group('PaymentVerifier.classify', () {
    test('paid/completed (payment)', () {
      expect(PaymentVerifier.classify({'status': 'paid'}), PaymentStatus.paid);
      expect(
        PaymentVerifier.classify({'payment_status': 'completed'}),
        PaymentStatus.paid,
      );
    });
    test('status processing без CAPTURED → pending', () {
      expect(
        PaymentVerifier.classify({'status': 'processing'}),
        PaymentStatus.pending,
      );
    });
    test('payment_status приоритетнее status заказа', () {
      expect(
        PaymentVerifier.classify({
          'status': 'processing',
          'payment_status': 'pending',
        }),
        PaymentStatus.pending,
      );
      expect(
        PaymentVerifier.classify({
          'status': 'processing',
          'payment_status': 'paid',
        }),
        PaymentStatus.paid,
      );
    });
    test('order_status processing/completed', () {
      expect(
        PaymentVerifier.classify({'order_status': 'processing'}),
        PaymentStatus.paid,
      );
      expect(
        PaymentVerifier.classify({'order_status': 'completed'}),
        PaymentStatus.paid,
      );
    });
    test('failed/cancelled', () {
      expect(
        PaymentVerifier.classify({'status': 'failed'}),
        PaymentStatus.failed,
      );
      expect(
        PaymentVerifier.classify({'status': 'cancelled'}),
        PaymentStatus.failed,
      );
    });
    test('pending/пустой', () {
      expect(PaymentVerifier.classify({}), PaymentStatus.pending);
      expect(
        PaymentVerifier.classify({'status': 'pending'}),
        PaymentStatus.pending,
      );
    });
  });

  group('PaymentVerifier.verifyPaid', () {
    test('paid → true (первый endpoint)', () async {
      final client = MockClient((req) async {
        if (req.url.path.contains('/api/payment/check-status')) {
          return _json({'success': true, 'status': 'paid'});
        }
        return _json({'success': true, 'status': 'pending'});
      });
      final r = await PaymentVerifier.verifyPaid(
        baseUrl: 'https://x',
        orderId: 1,
        paymentUrl: 'https://x/pay',
        token: 't',
        client: client,
      );
      expect(r, isTrue);
    });
    test('pending → false (оба endpoint)', () async {
      final client = MockClient(
        (_) async => _json({'success': true, 'status': 'pending'}),
      );
      final r = await PaymentVerifier.verifyPaid(
        baseUrl: 'https://x',
        orderId: 1,
        paymentUrl: 'https://x/pay',
        token: 't',
        client: client,
      );
      expect(r, isFalse);
    });
    test('fallback /api/orders/status → paid', () async {
      final client = MockClient((req) async {
        if (req.url.path.contains('/api/orders/status')) {
          return _json({'success': true, 'order_status': 'completed'});
        }
        return _json({'success': true, 'status': 'pending'});
      });
      final r = await PaymentVerifier.verifyPaid(
        baseUrl: 'https://x',
        orderId: 1,
        paymentUrl: 'https://x/pay',
        token: 't',
        client: client,
      );
      expect(r, isTrue);
    });
    test('yandex-pay endpoint', () async {
      final client = MockClient((req) async {
        if (req.url.path.contains('yandex-pay-check-status')) {
          return _json({'success': true, 'status': 'paid'});
        }
        return _json({'success': true, 'status': 'pending'});
      });
      final r = await PaymentVerifier.verifyPaid(
        baseUrl: 'https://x',
        orderId: 1,
        paymentUrl: 'https://x/yandex-pay',
        token: 't',
        client: client,
      );
      expect(r, isTrue);
    });
    test('сеть упала → false', () async {
      final client = MockClient((_) async => throw Exception('net'));
      final r = await PaymentVerifier.verifyPaid(
        baseUrl: 'https://x',
        orderId: 1,
        paymentUrl: 'https://x/pay',
        token: 't',
        client: client,
      );
      expect(r, isFalse);
    });
  });
}
