// lib/screens/profile/order_detail_outcomes.dart
//
// Результат действия по заказу (API-обёртки OrderDetailActions).
// Sealed Outcome<T>: успех с данными или ошибка (ApiError).
// Не alias: имена методов (cancelPreview/track/...) задают семантику,
// тип Outcome<T> — единый, без дублей.

import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/result.dart';

/// Результат действия: успех или ошибка.
sealed class Outcome<T> {
  /// Создаёт результат.
  const Outcome();

  /// Успех.
  const factory Outcome.success(T value) = OutcomeSuccess<T>;

  /// Ошибка.
  const factory Outcome.failure(ApiError error) = OutcomeFailure<T>;

  /// Успех?
  bool get isSuccess => this is OutcomeSuccess<T>;

  /// Ошибка?
  bool get isFailure => this is OutcomeFailure<T>;

  /// Значение (если успех).
  T? get valueOrNull =>
      this is OutcomeSuccess<T> ? (this as OutcomeSuccess<T>).value : null;

  /// Ошибка (если failure).
  ApiError? get errorOrNull =>
      this is OutcomeFailure<T> ? (this as OutcomeFailure<T>).error : null;

  /// Из `Result<T>` (OrdersApi/AuthService) → `Outcome<T>`.
  static Outcome<T> fromResult<T>(Result<T> result) {
    return switch (result) {
      Success<T>(value: final v) => Outcome.success(v),
      Failure<T>(error: final e) => Outcome.failure(e),
    };
  }
}

/// Успех.
final class OutcomeSuccess<T> extends Outcome<T> {
  /// Создаёт успех.
  const OutcomeSuccess(this.value);

  /// Значение.
  final T value;
}

/// Ошибка.
final class OutcomeFailure<T> extends Outcome<T> {
  /// Создаёт ошибку.
  const OutcomeFailure(this.error);

  /// Ошибка.
  final ApiError error;
}
