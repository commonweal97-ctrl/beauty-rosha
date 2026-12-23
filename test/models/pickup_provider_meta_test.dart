import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('metaFor', () {
    test('известный провайдер -> из pickupProviderMeta', () {
      final m = metaFor('yandex', Colors.grey);
      expect(m.name, 'Яндекс');
      expect(m.color, pickupProviderMeta['yandex']!.color);
    });
    test('ozon -> Ozon', () {
      expect(metaFor('ozon', Colors.grey).name, 'Ozon');
    });
    test('неизвестный -> fallback «ПВЗ» + fallbackColor', () {
      final m = metaFor('unknown', Colors.red);
      expect(m.name, 'ПВЗ');
      expect(m.color, Colors.red);
      expect(m.logoAsset, '');
    });
    test('пустой -> fallback', () {
      expect(metaFor('', Colors.blue).name, 'ПВЗ');
    });
    test('pickupProviderMeta содержит 5 провайдеров', () {
      expect(pickupProviderMeta.length, 5);
    });
  });
}
