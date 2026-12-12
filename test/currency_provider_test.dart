// test/currency_provider_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';

void main() {
  group('CurrencyProvider (unit, без сети)', () {
    late CurrencyProvider c;

    setUp(() {
      c = CurrencyProvider();
    });

    test('default: RUB, rate=1', () {
      expect(c.currency, 'RUB');
      expect(c.rate, 1.0);
      expect(c.symbol, '₽');
      expect(c.fontFamily, null);
    });

    test('setFromInit: BYN', () {
      c.setFromInit('BYN');
      expect(c.currency, 'BYN');
      expect(c.symbol, '\u{E901}');
      expect(c.fontFamily, 'NBRB');
      expect(c.symbolFontSize, 22.0);
    });

    test('setFromInit: KZT', () {
      c.setFromInit('KZT');
      expect(c.currency, 'KZT');
      expect(c.symbol, '₸');
    });

    test('unknown currency → fallback ₽', () {
      c.setFromInit('USD');
      expect(c.symbol, '₽');
      expect(c.fontFamily, null);
    });

    test('convert: RUB — 1:1', () {
      c.setFromInit('RUB');
      expect(c.convert(1999.0), 1999.0);
      expect(c.convert(0), 0);
    });

    test('convert: BYN — rate защита (rate<=0 → 1:1)', () {
      c.setFromInit('BYN');
      expect(c.convert(1999.0), 1999.0);
    });

    test('formatConverted: целые, копейки, 0, отрицательные', () {
      c.setFromInit('RUB');
      expect(c.formatConverted(1999), '1999');
      expect(c.formatConverted(1999.5), '1999.50');
      expect(c.formatConverted(0), '0');
      expect(c.formatConverted(-5), '0');
    });
  });
}
