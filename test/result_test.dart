// test/result_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/result.dart';

void main() {
  group('Result<T> (sealed Success/Failure)', () {
    test('Result.success: isSuccess, valueOrNull, errorOrNull=null', () {
      const r = Result<int>.success(42);
      expect(r.isSuccess, true);
      expect(r.isFailure, false);
      expect(r.valueOrNull, 42);
      expect(r.errorOrNull, null);
      expect(r, isA<Success<int>>());
    });

    test('Result.failure: isFailure, errorOrNull, valueOrNull=null', () {
      const err = NetworkError('offline');
      const r = Result<int>.failure(err);
      expect(r.isSuccess, false);
      expect(r.isFailure, true);
      expect(r.errorOrNull, err);
      expect(r.valueOrNull, null);
      expect(r, isA<Failure<int>>());
    });

    test('map: Success → Success (тип меняется)', () {
      const r = Result<int>.success(10);
      final mapped = r.map((v) => 'v=$v');
      expect(mapped, isA<Success<String>>());
      expect(mapped.valueOrNull, 'v=10');
    });

    test('map: Failure → Failure (ошибка сохраняется)', () {
      const err = TimeoutError('20s');
      const r = Result<int>.failure(err);
      final mapped = r.map((v) => 'v=$v');
      expect(mapped, isA<Failure<String>>());
      expect(mapped.errorOrNull, err);
      expect(mapped.valueOrNull, null);
    });

    test('onSuccess: вызывается на Success, возвращает this', () {
      var called = 0;
      const r = Result<int>.success(5);
      final out = r.onSuccess((v) => called = v);
      expect(called, 5);
      expect(identical(out, r), true);
    });

    test('onSuccess: НЕ вызывается на Failure', () {
      var called = false;
      const r = Result<int>.failure(UnknownError('x'));
      r.onSuccess((_) => called = true);
      expect(called, false);
    });

    test('onFailure: вызывается на Failure с ошибкой', () {
      ApiError? captured;
      const err = BusinessError('sold out');
      const r = Result<int>.failure(err);
      final out = r.onFailure((e) => captured = e);
      expect(captured, err);
      expect(identical(out, r), true);
    });

    test('onFailure: НЕ вызывается на Success', () {
      var called = false;
      const r = Result<int>.success(1);
      r.onFailure((_) => called = true);
      expect(called, false);
    });

    test('цепочка: map → onSuccess → onFailure', () {
      var ok = 0;
      var fail = 0;
      const Result<int> good = Result.success(7);
      good.map((v) => v * 2).onSuccess((v) => ok = v).onFailure((_) => fail++);
      expect(ok, 14);
      expect(fail, 0);

      const Result<int> bad = Result.failure(ParseError('json'));
      bad.map((v) => v * 2).onSuccess((_) => ok++).onFailure((_) => fail++);
      expect(fail, 1);
    });
  });
}
