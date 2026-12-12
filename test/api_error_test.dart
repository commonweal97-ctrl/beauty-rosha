// test/api_error_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:beauty_rosha/core/api_error.dart';

void main() {
  group('ApiError (sealed, 6 подтипов)', () {
    test('NetworkError: userMessage, isRetryable, isBlocking=false', () {
      const e = NetworkError('conn refused');
      expect(e.userMessage, 'Нет соединения с интернетом');
      expect(e.isRetryable, true);
      expect(e.isBlocking, false);
      expect(e.message, 'conn refused');
    });

    test('NetworkError: isBlocking=true (явно)', () {
      const e = NetworkError('x', isBlocking: true);
      expect(e.isBlocking, true);
    });

    test('TimeoutError: userMessage, isBlocking, isRetryable', () {
      const e = TimeoutError('20s');
      expect(e.userMessage, 'Превышено время ожидания');
      expect(e.isBlocking, true);
      expect(e.isRetryable, true);
    });

    test('ServerError: statusCode=500 → retryable', () {
      const e = ServerError('ISE', statusCode: 500);
      expect(e.userMessage, 'Ошибка на сервере');
      expect(e.isRetryable, true);
      expect(e.statusCode, 500);
    });

    test('ServerError: statusCode=404 → НЕ retryable', () {
      const e = ServerError('NF', statusCode: 404);
      expect(e.isRetryable, false);
    });

    test('ServerError: statusCode=null → retryable', () {
      const e = ServerError('no code');
      expect(e.isRetryable, true);
      expect(e.statusCode, null);
    });

    test('ParseError: не retryable', () {
      const e = ParseError('bad json');
      expect(e.userMessage, 'Ошибка обработки данных');
      expect(e.isRetryable, false);
    });

    test('BusinessError: userMessage = message, payload, не retryable', () {
      const e = BusinessError(
        'Товар закончился',
        payload: {'code': 'OUT_OF_STOCK'},
      );
      expect(e.userMessage, 'Товар закончился');
      expect(e.payload['code'], 'OUT_OF_STOCK');
      expect(e.isRetryable, false);
    });

    test('BusinessError: пустой message → fallback', () {
      const e = BusinessError('');
      expect(e.userMessage, 'Что-то пошло не так');
    });

    test('UnknownError: userMessage, не retryable', () {
      const e = UnknownError('???');
      expect(e.userMessage, 'Что-то пошло не так');
      expect(e.isRetryable, false);
    });

    test('toString: содержит runtimeType и message', () {
      const e = ServerError('boom', statusCode: 500);
      expect(e.toString(), contains('ServerError'));
      expect(e.toString(), contains('boom'));
    });
  });
}
