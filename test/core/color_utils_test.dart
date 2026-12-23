import 'package:beauty_rosha/core/color_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('hexToColor', () {
    test('1. #RRGGBB', () {
      expect(hexToColor('#FF0000'), const Color(0xFFFF0000));
      expect(hexToColor('#4CAF50'), const Color(0xFF4CAF50));
    });

    test('2. RRGGBB без решётки', () {
      expect(hexToColor('00FF00'), const Color(0xFF00FF00));
    });

    test('3. #RGB (короткий)', () {
      expect(hexToColor('#ccc'), const Color(0xFFCCCCCC));
      expect(hexToColor('#f0a'), const Color(0xFFFF00AA));
    });

    test('4. #AARRGGBB', () {
      expect(hexToColor('#80FF0000'), const Color(0x80FF0000));
    });

    test('5. null / пусто -> fallback', () {
      expect(hexToColor(null), Colors.black);
      expect(hexToColor(''), Colors.black);
      expect(hexToColor('   '), Colors.black);
    });

    test('6. невалидный -> fallback', () {
      expect(hexToColor('zzz', fallback: Colors.grey), Colors.grey);
      expect(hexToColor('#12', fallback: Colors.red), Colors.red);
    });
  });
}
