import 'package:flutter_test/flutter_test.dart';

import 'package:beauty_rosha/core/product_price_display.dart';

void main() {
  group('ProductPriceDisplay.fromJson (SSOT сервера, правило 120)', () {
    test('sale — primary=sale, secondary=price, strikethrough', () {
      final d = ProductPriceDisplay.fromJson(<String, dynamic>{
        'primary': 109.0,
        'primary_kind': 'sale',
        'secondary': 126.0,
        'secondary_strikethrough': true,
        'show_card_icon': false,
      });
      expect(d.primaryPrice, 109.0);
      expect(d.isSale, isTrue);
      expect(d.secondaryPrice, 126.0);
      expect(d.strikethroughSecondary, isTrue);
      expect(d.showCardIcon, isFalse);
    });

    test('card + hasCard — primary=card, secondary=price, strikethrough', () {
      final d = ProductPriceDisplay.fromJson(<String, dynamic>{
        'primary': 119.0,
        'primary_kind': 'card',
        'secondary': 126.0,
        'secondary_strikethrough': true,
        'show_card_icon': true,
      });
      expect(d.primaryPrice, 119.0);
      expect(d.isSale, isFalse);
      expect(d.secondaryPrice, 126.0);
      expect(d.strikethroughSecondary, isTrue);
      expect(d.showCardIcon, isTrue);
    });

    test('card без карты (гость) — secondary НЕ перечёркнута', () {
      final d = ProductPriceDisplay.fromJson(<String, dynamic>{
        'primary': 119.0,
        'primary_kind': 'card',
        'secondary': 126.0,
        'secondary_strikethrough': false,
        'show_card_icon': true,
      });
      expect(d.primaryPrice, 119.0);
      expect(d.secondaryPrice, 126.0);
      expect(d.strikethroughSecondary, isFalse);
      expect(d.showCardIcon, isTrue);
    });

    test('regular — secondary=null, без иконки', () {
      final d = ProductPriceDisplay.fromJson(<String, dynamic>{
        'primary': 126.0,
        'primary_kind': 'regular',
        'secondary': null,
        'secondary_strikethrough': false,
        'show_card_icon': false,
      });
      expect(d.primaryPrice, 126.0);
      expect(d.secondaryPrice, isNull);
      expect(d.strikethroughSecondary, isFalse);
      expect(d.showCardIcon, isFalse);
      expect(d.isSale, isFalse);
    });

    test('sale важнее card (109/119/126)', () {
      final d = ProductPriceDisplay.fromJson(<String, dynamic>{
        'primary': 109.0,
        'primary_kind': 'sale',
        'secondary': 126.0,
        'secondary_strikethrough': true,
        'show_card_icon': false,
      });
      expect(d.primaryPrice, 109.0);
      expect(d.isSale, isTrue);
      expect(d.showCardIcon, isFalse);
    });

    test('toJson → fromJson round-trip', () {
      const orig = ProductPriceDisplay(
        primaryPrice: 350,
        secondaryPrice: 368,
        strikethroughSecondary: false,
        isSale: false,
        showCardIcon: true,
      );
      final d = ProductPriceDisplay.fromJson(orig.toJson());
      expect(d.primaryPrice, 350.0);
      expect(d.secondaryPrice, 368.0);
      expect(d.strikethroughSecondary, isFalse);
      expect(d.showCardIcon, isTrue);
      expect(d.isSale, isFalse);
    });
  });

  group('ProductPriceDisplay.fallback (зеркало displayFor, старые данные)', () {
    test('regular: обычная цена', () {
      final d = ProductPriceDisplay.fallback(price: 1157);
      expect(d.primaryPrice, 1157);
      expect(d.isSale, isFalse);
      expect(d.secondaryPrice, isNull);
      expect(d.strikethroughSecondary, isFalse);
      expect(d.showCardIcon, isFalse);
    });

    test('sale важнее карты, secondary зачёркнут', () {
      final d = ProductPriceDisplay.fallback(
        price: 1157,
        salePrice: 999,
        cardPrice: 1099,
        hasCard: true,
      );
      expect(d.primaryPrice, 999);
      expect(d.isSale, isTrue);
      expect(d.secondaryPrice, 1157);
      expect(d.strikethroughSecondary, isTrue);
      expect(d.showCardIcon, isFalse);
    });

    test('card + hasCard: платит по карте, secondary зачёркнут', () {
      final d = ProductPriceDisplay.fallback(
        price: 1157,
        cardPrice: 1099,
        hasCard: true,
      );
      expect(d.primaryPrice, 1099);
      expect(d.isSale, isFalse);
      expect(d.secondaryPrice, 1157);
      expect(d.strikethroughSecondary, isTrue);
      expect(d.showCardIcon, isTrue);
    });

    test('card + гость: стимул card_price, secondary НЕ зачёркнут', () {
      final d = ProductPriceDisplay.fallback(price: 1157, cardPrice: 1099);
      expect(d.primaryPrice, 1099);
      expect(d.isSale, isFalse);
      expect(d.secondaryPrice, 1157);
      expect(d.strikethroughSecondary, isFalse);
      expect(d.showCardIcon, isTrue);
    });
  });
}
