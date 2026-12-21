import 'package:beauty_rosha/services/payment_verifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('PaymentVerifier.classify', () {
    test('paid', () {
      expect(PaymentVerifier.classify({'status': 'paid'}), PaymentStatus.paid);
    });
    test('completed', () {
      expect(
        PaymentVerifier.classify({'payment_status': 'completed'}),
        PaymentStatus.paid,
      );
    });
    test('processing (order)', () {
      expect(
        PaymentVerifier.classify({'order_status': 'processing'}),
        PaymentStatus.paid,
      );
    });
    test('processing (yandex payment) → pending', () {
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
    });
    test('failed', () {
      expect(
        PaymentVerifier.classify({'status': 'failed'}),
        PaymentStatus.failed,
      );
    });
    test('cancelled (order)', () {
      expect(
        PaymentVerifier.classify({'order_status': 'cancelled'}),
        PaymentStatus.failed,
      );
    });
    test('pending (пусто)', () {
      expect(
        PaymentVerifier.classify(<String, dynamic>{}),
        PaymentStatus.pending,
      );
    });
    test('pending (неизвестный)', () {
      expect(
        PaymentVerifier.classify({'status': 'new'}),
        PaymentStatus.pending,
      );
    });
  });

  group('PaymentVerifier.endpointFor', () {
    test('yandex-pay → отдельный endpoint', () {
      expect(
        PaymentVerifier.endpointFor('https://pay.yandex.ru?yandex-pay'),
        '/api/payment/yandex-pay-check-status',
      );
    });
    test('другой → общий endpoint', () {
      expect(
        PaymentVerifier.endpointFor('https://pay.example/sbp'),
        '/api/payment/check-status',
      );
    });
  });
  group('PaymentVerifier.checkStatus', () {
    test('200 paid -> PaymentStatus.paid', () async {
      final client = MockClient(
        (req) async => http.Response(
          '{"status":"paid"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.yandex.ru?yandex-pay',
        orderId: 42,
        token: 'tok',
        client: client,
      );
      expect(r, PaymentStatus.paid);
    });

    test('200 failed -> PaymentStatus.failed', () async {
      final client = MockClient(
        (req) async => http.Response(
          '{"status":"failed"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.example/sbp',
        orderId: 42,
        client: client,
      );
      expect(r, PaymentStatus.failed);
    });

    test('200 processing (yandex) -> PaymentStatus.pending', () async {
      final client = MockClient(
        (req) async => http.Response(
          '{"success":true,"status":"processing"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.yandex.ru?yandex-pay',
        orderId: 42,
        token: 'tok',
        client: client,
      );
      expect(r, PaymentStatus.pending);
    });

    test('200 pending -> PaymentStatus.pending', () async {
      final client = MockClient(
        (req) async => http.Response(
          '{"status":"new"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.example/sbp',
        orderId: 42,
        client: client,
      );
      expect(r, PaymentStatus.pending);
    });

    test('401 -> PaymentStatus.pending', () async {
      final client = MockClient((req) async => http.Response('', 401));
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.example/sbp',
        orderId: 42,
        client: client,
      );
      expect(r, PaymentStatus.pending);
    });

    test('timeout -> PaymentStatus.pending', () async {
      final client = MockClient((req) async {
        await Future<void>.delayed(const Duration(seconds: 10));
        return http.Response('{"status":"paid"}', 200);
      });
      final r = await PaymentVerifier.checkStatus(
        baseUrl: 'https://example.test',
        paymentUrl: 'https://pay.example/sbp',
        orderId: 42,
        client: client,
      );
      expect(r, PaymentStatus.pending);
    });
  });
}
