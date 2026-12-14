import 'package:beauty_rosha/services/payment_verifier.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
