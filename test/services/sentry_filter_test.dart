// test/services/sentry_filter_test.dart
import 'package:beauty_rosha/services/sentry_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

SentryEvent _event({Object? throwable, String? message}) {
  return SentryEvent(
    throwable: throwable,
    message: message == null ? null : SentryMessage(message),
  );
}

void main() {
  group('isNetworkNoise', () {
    test('ClientException -> true', () {
      expect(
        isNetworkNoise(_event(throwable: Exception('ClientException: ...'))),
        isTrue,
      );
    });

    test('HandshakeException -> true', () {
      expect(
        isNetworkNoise(
          _event(throwable: Exception('HandshakeException: ...')),
        ),
        isTrue,
      );
    });

    test('OSError -> true', () {
      expect(
        isNetworkNoise(_event(throwable: Exception('OSError: ...'))),
        isTrue,
      );
    });

    test('SocketException -> true', () {
      expect(
        isNetworkNoise(_event(throwable: Exception('SocketException: ...'))),
        isTrue,
      );
    });

    test('Connection closed -> true', () {
      expect(
        isNetworkNoise(_event(message: 'Connection closed while receiving data')),
        isTrue,
      );
    });

    test('Connection terminated -> true', () {
      expect(
        isNetworkNoise(_event(message: 'Connection terminated during handshake')),
        isTrue,
      );
    });

    test('Bad file descriptor -> true', () {
      expect(
        isNetworkNoise(_event(message: 'Bad file descriptor, errno = 9')),
        isTrue,
      );
    });

    test('No address associated with hostname -> true', () {
      expect(
        isNetworkNoise(
          _event(message: 'No address associated with hostname, errno = 7'),
        ),
        isTrue,
      );
    });

    test('NoSuchMethodError + SharedPreferencesApiRegistrar -> true', () {
      expect(
        isNetworkNoise(
          _event(
            message: 'NoSuchMethodError: '
                'SharedPreferencesApiRegistrar.getAll',
          ),
        ),
        isTrue,
      );
    });

    test('NoSuchMethodError без SharedPreferencesApiRegistrar -> false', () {
      expect(
        isNetworkNoise(
          _event(message: 'NoSuchMethodError: someOtherClass.method'),
        ),
        isFalse,
      );
    });

    test('обычная ошибка StateError -> false', () {
      expect(
        isNetworkNoise(_event(throwable: StateError('bad state'))),
        isFalse,
      );
    });

    test('обычная ошибка TypeError -> false', () {
      expect(
        isNetworkNoise(_event(throwable: TypeError())),
        isFalse,
      );
    });

    test('пустое событие -> false', () {
      expect(isNetworkNoise(_event()), isFalse);
    });
  });
}
