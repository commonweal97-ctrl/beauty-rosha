import 'package:beauty_rosha/core/plural.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1 товар', () => expect(formatItemsCount(1), '1 товар'));
  test('2 товара', () => expect(formatItemsCount(2), '2 товара'));
  test('5 товаров', () => expect(formatItemsCount(5), '5 товаров'));
  test('11 товаров', () => expect(formatItemsCount(11), '11 товаров'));
  test('21 товар', () => expect(formatItemsCount(21), '21 товар'));
  test('22 товара', () => expect(formatItemsCount(22), '22 товара'));
  test('0 товаров', () => expect(formatItemsCount(0), '0 товаров'));

  group('itemsWord', () {
    test('0 → товаров', () => expect(itemsWord(0), 'товаров'));
    test('1 → товар', () => expect(itemsWord(1), 'товар'));
    test('2 → товара', () => expect(itemsWord(2), 'товара'));
    test('5 → товаров', () => expect(itemsWord(5), 'товаров'));
    test('11 → товаров', () => expect(itemsWord(11), 'товаров'));
    test('12 → товаров', () => expect(itemsWord(12), 'товаров'));
    test('21 → товар', () => expect(itemsWord(21), 'товар'));
    test('22 → товара', () => expect(itemsWord(22), 'товара'));
    test('25 → товаров', () => expect(itemsWord(25), 'товаров'));
  });
}
