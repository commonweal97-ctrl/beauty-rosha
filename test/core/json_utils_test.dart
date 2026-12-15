import 'package:beauty_rosha/core/json_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('asInt', () {
    test('int', () => expect(asInt(5), 5));
    test('num', () => expect(asInt(5.9), 5));
    test('String "150" → 150 (деньги)', () => expect(asInt('150'), 150));
    test('String " 42 " → 42', () => expect(asInt(' 42 '), 42));
    test('String нечисло → null', () => expect(asInt('abc'), isNull));
    test('null → null', () => expect(asInt(null), isNull));
  });

  test('asDouble: String-число парсится', () {
    expect(asDouble('12.5'), 12.5);
    expect(asDouble(' 42 '), 42);
    expect(asDouble('abc'), isNull);
  });
}
