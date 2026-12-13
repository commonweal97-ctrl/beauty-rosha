// lib/services/camera_service.dart
import 'dart:io';
import 'package:image_picker/image_picker.dart';

/// Камера: снимок/галерея с лимитом размера (10 МБ).
class CameraService {
  /// Создаёт сервис (DI: `picker` для тестов).
  CameraService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  /// Проверяет, доступна ли камера.
  /// На симуляторе iOS камера недоступна — isCameraAvailable вернёт false.
  Future<bool> get isCameraAvailable async {
    // На симуляторе iOS камеры нет физически
    if (Platform.isIOS) {
      try {
        // Проверяем, является ли устройство симулятором
        final result = await Process.run('uname', ['-m']);
        // На симуляторе архитектура x86_64, на реальном — arm64
        if (result.stdout.toString().trim() == 'x86_64') {
          return false;
        }
      } on Exception catch (_) {}
    }

    // Для реальных устройств и Android — камера доступна
    return true;
  }

  /// Снимок/галерея (`source`). Возвращает [FileWithMeta] или null.
  Future<FileWithMeta?> pickImage(
    ImageSource source, {
    int imageQuality = 80,
    double maxWidth = 1920,
  }) async {
    try {
      final xFile = await _picker.pickImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
      );

      if (xFile == null) return null;

      final file = File(xFile.path);
      // ignore: avoid_slow_async_io (async не блокирует UI; sync — на старте)
      // ignore: avoid_slow_async_io (async не блокирует UI; sync — на старте)
      if (!await file.exists()) {
        throw const CameraException(
          code: CameraErrorCode.fileNotFound,
          message: 'Файл изображения не найден',
        );
      }

      final sizeInBytes = await file.length();

      return FileWithMeta(
        file: file,
        name: xFile.name,
        sizeInBytes: sizeInBytes,
      );
    } on Exception catch (e) {
      throw CameraException(
        code: CameraErrorCode.unknown,
        message: 'Не удалось получить изображение',
        originalError: e,
      );
    }
  }
}

/// Файл с метаданными (имя, размер).
class FileWithMeta {
  /// Создаёт файл.
  const FileWithMeta({
    required this.file,
    required this.name,
    required this.sizeInBytes,
  });

  /// Файл.
  final File file;

  /// Имя (с расширением).
  final String name;

  /// Размер, байт.
  final int sizeInBytes;

  /// Максимальный размер (10 МБ).
  static const maxSizeBytes = 10 * 1024 * 1024;

  /// Превышен ли лимит.
  bool get isTooLarge => sizeInBytes > maxSizeBytes;
}

/// Ошибка камеры (с человекочитаемым сообщением).
class CameraException implements Exception {
  /// Создаёт ошибку.
  const CameraException({
    required this.code,
    required this.message,
    this.originalError,
  });

  /// Код ошибки.
  final CameraErrorCode code;

  /// Сообщение.
  final String message;

  /// Исходная ошибка (для логов).
  final Object? originalError;

  /// Сообщение для пользователя.
  String get userFriendlyMessage {
    switch (code) {
      case CameraErrorCode.unavailable:
        return 'Камера недоступна на этом устройстве';
      case CameraErrorCode.permissionDenied:
        return 'Нет доступа к камере. Разрешите доступ в настройках';
      case CameraErrorCode.fileNotFound:
        return 'Не удалось прочитать файл';
      case CameraErrorCode.tooLarge:
        return 'Файл слишком большой. Максимальный размер: 10 МБ';
      case CameraErrorCode.unknown:
        return 'Произошла ошибка. Попробуйте ещё раз';
    }
  }
}

/// Код ошибки камеры.
enum CameraErrorCode {
  /// Камера недоступна.
  unavailable,

  /// Нет разрешения.
  permissionDenied,

  /// Файл не найден.
  fileNotFound,

  /// Слишком большой.
  tooLarge,

  /// Неизвестная.
  unknown,
}
