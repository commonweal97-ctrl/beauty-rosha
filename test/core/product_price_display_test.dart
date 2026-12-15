import 'package:flutter_test/flutter_test.dart';

import 'package:beauty_rosha/core/product_price_display.dart';

void main() {
  group(
    'ProductPriceDisplay.resolve (SSOT: sale > card-if-hasCard > regular)',
    () {
      test('sale < price — приоритет sale, даже если есть карта', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          cardPrice: 950,
          salePrice: 800,
          hasActiveCard: true,
        );
        expect(d.primaryPrice, 800);
        expect(d.isSale, isTrue);
        expect(d.secondaryPrice, 1000);
        expect(d.strikethroughSecondary, isTrue);
        expect(d.showCardIcon, isFalse);
        expect(d.discountAmount, 200);
      });

      test('sale >= price — не sale, идёт card', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          cardPrice: 950,
          salePrice: 1000,
          hasActiveCard: true,
        );
        expect(d.primaryPrice, 950);
        expect(d.isSale, isFalse);
        expect(d.showCardIcon, isTrue);
      });

      test('card при hasActiveCard=true — цена по карте', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          cardPrice: 950,
          hasActiveCard: true,
        );
        expect(d.primaryPrice, 950);
        expect(d.secondaryPrice, 1000);
        expect(d.strikethroughSecondary, isTrue);
        expect(d.showCardIcon, isTrue);
      });

      test('card при hasActiveCard=false — НЕ применяется (regular)', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          cardPrice: 950,
          hasActiveCard: false,
        );
        expect(d.primaryPrice, 1000);
        expect(d.secondaryPrice, isNull);
        expect(d.showCardIcon, isFalse);
        expect(d.discountAmount, isNull);
      });

      test('cardPrice null — regular', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          hasActiveCard: true,
        );
        expect(d.primaryPrice, 1000);
        expect(d.showCardIcon, isFalse);
      });

      test('cardPrice == price — не distinct', () {
        final d = ProductPriceDisplay.resolve(
          regularPrice: 1000,
          cardPrice: 1000,
          hasActiveCard: true,
        );
        expect(d.primaryPrice, 1000);
        expect(d.secondaryPrice, isNull);
        expect(d.showCardIcon, isFalse);
      });
    },
  );
}
