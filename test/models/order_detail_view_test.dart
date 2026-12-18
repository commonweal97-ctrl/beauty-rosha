import 'package:beauty_rosha/models/order_detail_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseDeliveryData', () {
    test('строка JSON → Map', () {
      final m = OrderDetailView.parseDeliveryData('{"provider":"cdek"}');
      expect(m['provider'], 'cdek');
    });

    test('Map → Map (копия)', () {
      final m = OrderDetailView.parseDeliveryData({'provider': 'ozon'});
      expect(m['provider'], 'ozon');
    });

    test('невалидная строка → пустой Map', () {
      expect(OrderDetailView.parseDeliveryData('not json'), isEmpty);
    });

    test('null → пустой Map', () {
      expect(OrderDetailView.parseDeliveryData(null), isEmpty);
    });
  });

  test('fromOrder — subtotal из сервера приоритетнее формулы', () {
    final v = OrderDetailView.fromOrder({
      'total': 1000,
      'sale_discount': 100,
      'loyalty_discount': 50,
      'promo_discount': 0,
      'first_order_discount': 0,
      'bonus_discount': 0,
      'delivery_cost': 200,
      'subtotal':
          1350, // сервер: 1000+100+50+0+0+0-200 = 950, но сервер говорит 1350
    });
    expect(v.subtotal, 1350);
  });

  group('fromOrder — деньги', () {
    test('subtotal без поля — 0 (fallback убран, SSOT сервер)', () {
      final v = OrderDetailView.fromOrder({
        'sale_discount': 100,
        'loyalty_discount': 50,
        'promo_discount': 25,
        'first_order_discount': 10,
        'bonus_discount': 15,
        'delivery_cost': 300,
        'total': 1000,
      });
      expect(v.subtotal, 0);
      expect(v.total, 1000);
    });

    test('строковые числа парсятся', () {
      final v = OrderDetailView.fromOrder({
        'total': '1500',
        'delivery_cost': '200.5',
      });
      expect(v.total, 1500);
      expect(v.deliveryCost, 200.5);
    });

    test('пустой заказ → нули', () {
      final v = OrderDetailView.fromOrder({});
      expect(v.total, 0);
      expect(v.subtotal, 0);
    });
  });

  group('fromOrder — статусы', () {
    test('не оплачен, processing → canPay/canCancel true', () {
      final v = OrderDetailView.fromOrder({
        'payment_status': 'pending',
        'status': 'processing',
      });
      expect(v.canPay, isTrue);
      expect(v.canCancel, isTrue);
    });

    test('оплачен → canPay false, canCancel true', () {
      final v = OrderDetailView.fromOrder({
        'payment_status': 'paid',
        'status': 'processing',
      });
      expect(v.canPay, isFalse);
      expect(v.canCancel, isTrue);
    });

    test('completed → canPay/canCancel false', () {
      final v = OrderDetailView.fromOrder({'status': 'completed'});
      expect(v.canPay, isFalse);
      expect(v.canCancel, isFalse);
    });

    test('cancelled → canPay/canCancel false', () {
      final v = OrderDetailView.fromOrder({'status': 'cancelled'});
      expect(v.canPay, isFalse);
      expect(v.canCancel, isFalse);
    });
  });

  group('fromOrder — трекинг', () {
    test('pickup-point + cdek + exported → showTracking true', () {
      final v = OrderDetailView.fromOrder({
        'delivery_method': 'pickup-point',
        'delivery_data': {'provider': 'cdek'},
        'cdek_export_status': 'success',
      });
      expect(v.provider, 'cdek');
      expect(v.showTracking, isTrue);
    });

    test('не exported → showTracking false', () {
      final v = OrderDetailView.fromOrder({
        'delivery_method': 'pickup-point',
        'delivery_data': {'provider': 'cdek'},
      });
      expect(v.showTracking, isFalse);
    });

    test('courier → showTracking false', () {
      final v = OrderDetailView.fromOrder({
        'delivery_method': 'courier',
        'delivery_data': {'provider': 'cdek'},
        'cdek_export_status': 'success',
      });
      expect(v.showTracking, isFalse);
    });
  });

  group('fromOrder — SSOT-флаги (правило 120)', () {
    test(
      'can_pay/can_cancel/show_tracking/show_delivery_progress с сервера',
      () {
        final v = OrderDetailView.fromOrder({
          'status': 'payment_failed',
          'can_pay': false,
          'can_cancel': false,
          'show_tracking': false,
          'show_delivery_progress': false,
        });
        expect(v.canPay, isFalse);
        expect(v.canCancel, isFalse);
        expect(v.showTracking, isFalse);
        expect(v.showDeliveryProgress, isFalse);
      },
    );

    test('awaiting_payment — сервер разрешил оплату', () {
      final v = OrderDetailView.fromOrder({
        'status': 'awaiting_payment',
        'payment_status': 'pending',
        'can_pay': true,
        'can_cancel': true,
        'show_tracking': false,
        'show_delivery_progress': true,
      });
      expect(v.canPay, isTrue);
      expect(v.canCancel, isTrue);
      expect(v.showTracking, isFalse);
      expect(v.showDeliveryProgress, isTrue);
    });

    test('fallback без полей: payment_failed → всё false, доставка скрыта', () {
      final v = OrderDetailView.fromOrder({'status': 'payment_failed'});
      expect(v.canPay, isFalse);
      expect(v.canCancel, isFalse);
      expect(v.showTracking, isFalse);
      expect(v.showDeliveryProgress, isFalse);
    });

    test('fallback без полей: cancelled/returned → доставка скрыта', () {
      for (final s in ['cancelled', 'returned']) {
        final v = OrderDetailView.fromOrder({'status': s});
        expect(v.showDeliveryProgress, isFalse, reason: s);
        expect(v.canPay, isFalse, reason: s);
        expect(v.canCancel, isFalse, reason: s);
      }
    });

    test('fallback без полей: shipping → доставка видна', () {
      final v = OrderDetailView.fromOrder({
        'status': 'shipping',
        'payment_status': 'paid',
      });
      expect(v.showDeliveryProgress, isTrue);
    });
  });

  group('fromOrder — SSOT статуса (правило 120)', () {
    test('status_text/color/class с сервера', () {
      final v = OrderDetailView.fromOrder({
        'status': 'payment_failed',
        'status_text': 'Не удался',
        'status_color': '#b45309',
        'status_class': 'cancelled',
      });
      expect(v.statusText, 'Не удался');
      expect(v.statusColor, '#b45309');
      expect(v.statusClass, 'cancelled');
    });

    test('без полей статуса → null (старые данные)', () {
      final v = OrderDetailView.fromOrder({'status': 'processing'});
      expect(v.statusText, isNull);
      expect(v.statusColor, isNull);
      expect(v.statusClass, isNull);
    });

    test('cancelled → text/color/class с сервера', () {
      final v = OrderDetailView.fromOrder({
        'status': 'cancelled',
        'status_text': 'Отменён',
        'status_color': '#B0B0B0',
        'status_class': 'cancelled',
      });
      expect(v.statusText, 'Отменён');
      expect(v.statusColor, '#B0B0B0');
      expect(v.statusClass, 'cancelled');
    });
  });
}
