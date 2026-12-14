import 'package:beauty_rosha/core/bonus_rate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BonusRate.fromJson', () {
    test('полный JSON (BYN + subunit)', () {
      final r = BonusRate.fromJson(<String, dynamic>{
        'amount': 0.04,
        'currency': 'BYN',
        'decimals': 2,
        'symbol': 'BYN',
        'formatted': '0.04 BYN',
        'label': '1 бонус = 0.04 BYN',
        'subunit_label': '4 копейки',
      });
      expect(r.amount, 0.04);
      expect(r.currency, 'BYN');
      expect(r.decimals, 2);
      expect(r.symbol, 'BYN');
      expect(r.formatted, '0.04 BYN');
      expect(r.label, '1 бонус = 0.04 BYN');
      expect(r.subunitLabel, '4 копейки');
    });

    test('пустой JSON → fallbacks (RUB)', () {
      final r = BonusRate.fromJson(<String, dynamic>{});
      expect(r.amount, 0.0);
      expect(r.currency, 'RUB');
      expect(r.decimals, 0);
      expect(r.symbol, '₽');
      expect(r.formatted, '1 ₽');
      expect(r.label, '1 бонус = 1 ₽');
      expect(r.subunitLabel, isNull);
    });

    test('int для amount/decimals → double/int (num)', () {
      final r = BonusRate.fromJson(<String, dynamic>{
        'amount': 6,
        'currency': 'KZT',
        'decimals': 0,
        'symbol': '₸',
        'formatted': '6 ₸',
        'label': '1 бонус = 6 ₸',
      });
      expect(r.amount, 6.0);
      expect(r.amount, isA<double>());
      expect(r.decimals, 0);
      expect(r.decimals, isA<int>());
      expect(r.subunitLabel, isNull);
    });
  });

  group('BonusRate.toJson', () {
    test('round-trip сохраняет все поля', () {
      final src = <String, dynamic>{
        'amount': 0.04,
        'currency': 'BYN',
        'decimals': 2,
        'symbol': 'BYN',
        'formatted': '0.04 BYN',
        'label': '1 бонус = 0.04 BYN',
        'subunit_label': '4 копейки',
      };
      final restored = BonusRate.fromJson(BonusRate.fromJson(src).toJson());
      expect(restored.amount, 0.04);
      expect(restored.currency, 'BYN');
      expect(restored.decimals, 2);
      expect(restored.symbol, 'BYN');
      expect(restored.formatted, '0.04 BYN');
      expect(restored.label, '1 бонус = 0.04 BYN');
      expect(restored.subunitLabel, '4 копейки');
    });

    test('toJson с subunit=null → ключ есть, значение null', () {
      final j = BonusRate.fallbackRub.toJson();
      expect(j.containsKey('subunit_label'), isTrue);
      expect(j['subunit_label'], isNull);
    });
  });

  group('BonusRate.displayLabel', () {
    test('с subunitLabel → "1 бонус ≈ <subunit>"', () {
      final r = BonusRate.fromJson(<String, dynamic>{
        'amount': 0.04,
        'currency': 'BYN',
        'decimals': 2,
        'symbol': 'BYN',
        'formatted': '0.04 BYN',
        'label': '1 бонус = 0.04 BYN',
        'subunit_label': '4 копейки',
      });
      expect(r.displayLabel, '1 бонус ≈ 4 копейки');
    });

    test('без subunitLabel → label', () {
      expect(BonusRate.fallbackRub.displayLabel, '1 бонус = 1 ₽');
    });
  });

  group('BonusRate.fallbackRub', () {
    test('значения fallback', () {
      const r = BonusRate.fallbackRub;
      expect(r.amount, 1.0);
      expect(r.currency, 'RUB');
      expect(r.decimals, 0);
      expect(r.symbol, '₽');
      expect(r.formatted, '1 ₽');
      expect(r.label, '1 бонус = 1 ₽');
      expect(r.subunitLabel, isNull);
    });

    test('fallbackRub — const (compile-time)', () {
      // BonusRate.fallbackRub объявлен как const → доступен в const-контексте.
      const r = BonusRate.fallbackRub;
      expect(r.amount, 1.0);
    });
  });
}
