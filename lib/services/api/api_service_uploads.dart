// lib/services/api/api_service_uploads.dart
part of '../api_service.dart';

Future<Result<Map<String, dynamic>>> _uploadFileImpl(
  String path, {
  required String filePath,
  required String fileName,
  String fieldName = 'file',
  Map<String, String>? additionalFields,
}) async {
  if (ApiSession.cookies == null) await ApiService.loadCookies();

  final uri = Uri.parse('${ApiService.baseUrl}$path');
  ApiError? lastError;

  for (var attempt = 0; attempt <= ApiService._maxRetries; attempt++) {
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['User-Agent'] = 'BeautyRosha/1.0 (Flutter; Dart)';

      final cookies = ApiSession.cookies;
      if (cookies != null && cookies.isNotEmpty) {
        request.headers['Cookie'] = cookies;
        for (final cookie in cookies.split('; ')) {
          if (cookie.startsWith('csrf_token=')) {
            request.headers['X-CSRF-Token'] = cookie.replaceFirst(
              'csrf_token=',
              '',
            );
            break;
          }
        }
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          fieldName,
          filePath,
          filename: fileName,
        ),
      );

      if (additionalFields != null) {
        request.fields.addAll(additionalFields);
      }

      final streamed = await request.send().timeout(ApiService._uploadTimeout);
      final response = await http.Response.fromStream(streamed);
      ApiSession.save(response);

      if (response.body.isEmpty) {
        lastError = ParseError('Empty upload response from $path');
        if (attempt < ApiService._maxRetries) {
          await _backoff(attempt);
          continue;
        }
        return Result.failure(lastError);
      }

      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == false) {
          return Result.failure(
            BusinessError(
              (decoded['message'] as String?) ?? 'Upload failed',
              payload: decoded,
            ),
          );
        }
        return Result.success(decoded);
      } on FormatException catch (e, st) {
        return Result.failure(
          ParseError(
            'Invalid JSON from upload $path: $e',
            cause: e,
            stackTrace: st,
          ),
        );
      }
    } on Exception catch (e, st) {
      lastError = ApiErrorMapper.mapException(e, st, path);
      AppLogger.warning(
        ApiService._logTag,
        'uploadFile $path attempt ${attempt + 1}',
        e,
      );
      if (lastError.isRetryable && attempt < ApiService._maxRetries) {
        await _backoff(attempt);
        continue;
      }
      return Result.failure(lastError);
    }
  }

  return Result.failure(
    lastError ?? const UnknownError('Upload failed after retries'),
  );
}

Future<Result<Map<String, dynamic>>> _uploadMultipleFilesImpl(
  String path, {
  required List<String> filePaths,
  String fieldName = 'photos[]',
  Map<String, String>? additionalFields,
  String? videoPath,
}) async {
  if (ApiSession.cookies == null) await ApiService.loadCookies();

  final uri = Uri.parse('${ApiService.baseUrl}$path');
  ApiError? lastError;

  for (var attempt = 0; attempt <= ApiService._maxRetries; attempt++) {
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['User-Agent'] = 'BeautyRosha/1.0 (Flutter; Dart)';
      request.headers['Accept'] = 'application/json';

      final cookies = ApiSession.cookies;
      if (cookies != null && cookies.isNotEmpty) {
        request.headers['Cookie'] = cookies;
        for (final cookie in cookies.split('; ')) {
          if (cookie.startsWith('csrf_token=')) {
            request.headers['X-CSRF-Token'] = cookie.replaceFirst(
              'csrf_token=',
              '',
            );
            break;
          }
        }
      }

      for (final filePath in filePaths) {
        final fileName = filePath.split('/').last;
        request.files.add(
          await http.MultipartFile.fromPath(
            fieldName,
            filePath,
            filename: fileName,
          ),
        );
      }

      if (videoPath != null) {
        final videoName = videoPath.split('/').last;
        request.files.add(
          await http.MultipartFile.fromPath(
            'video',
            videoPath,
            filename: videoName,
          ),
        );
      }

      if (additionalFields != null) {
        request.fields.addAll(additionalFields);
      }

      final streamed = await request.send().timeout(
        ApiService._uploadMultipleTimeout,
      );
      final response = await http.Response.fromStream(streamed);
      ApiSession.save(response);

      if (response.body.isEmpty) {
        lastError = ParseError('Empty multi-upload response from $path');
        if (attempt < ApiService._maxRetries) {
          await _backoff(attempt);
          continue;
        }
        return Result.failure(lastError);
      }

      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == false) {
          return Result.failure(
            BusinessError(
              (decoded['message'] as String?) ?? 'Upload failed',
              payload: decoded,
            ),
          );
        }
        return Result.success(decoded);
      } on FormatException catch (e, st) {
        return Result.failure(
          ParseError(
            'Invalid JSON from multi-upload $path: $e',
            cause: e,
            stackTrace: st,
          ),
        );
      }
    } on Exception catch (e, st) {
      lastError = ApiErrorMapper.mapException(e, st, path);
      AppLogger.warning(
        ApiService._logTag,
        'uploadMultipleFiles $path attempt ${attempt + 1}',
        e,
      );
      if (lastError.isRetryable && attempt < ApiService._maxRetries) {
        await _backoff(attempt);
        continue;
      }
      return Result.failure(lastError);
    }
  }

  return Result.failure(
    lastError ?? const UnknownError('Multi-upload failed after retries'),
  );
}
