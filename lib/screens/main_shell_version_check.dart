// lib/screens/main_shell_version_check.dart
import 'dart:io';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/update/update_required_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _logTag = 'MainShell';

/// Проверяет минимальную версию приложения и показывает экран обновления.
Future<void> checkMainShellAppVersion(BuildContext context) async {
  final result = await ApiService.get('/api/app/version', forceRefresh: true);

  if (result.isFailure) {
    AppLogger.warning(
      _logTag,
      'app/version failed: ${result.errorOrNull?.message}',
    );
    return;
  }

  final response = result.valueOrNull;
  if (response == null || response['success'] != true) return;

  final data = (response['data'] as Map<String, dynamic>?) ?? {};
  final packageInfo = await PackageInfo.fromPlatform();
  final currentVersion = packageInfo.version;

  final minVersion = await _getMinVersionForPlatform(data);

  if (minVersion == null) return;
  if (!_isUpdateRequired(currentVersion, minVersion)) return;

  if (!context.mounted) return;
  await showGeneralDialog<bool>(
    context: context,
    barrierLabel: 'UpdateRequired',
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (context, animation, secondaryAnimation) {
      return const UpdateRequiredScreen();
    },
  );
}

Future<String?> _getMinVersionForPlatform(Map<String, dynamic> data) async {
  if (Platform.isIOS) {
    return data['min_version_ios'] as String? ?? data['min_version'] as String?;
  }

  if (Platform.isAndroid) {
    final isRuStore = await _isRuStoreInstall();
    if (isRuStore) {
      return data['min_version_rustore'] as String? ??
          data['min_version_android'] as String? ??
          data['min_version'] as String?;
    }
    return data['min_version_android'] as String? ??
        data['min_version'] as String?;
  }

  return data['min_version'] as String?;
}

Future<bool> _isRuStoreInstall() async {
  try {
    const channel = MethodChannel('beautyrosha/installer');
    final installer = await channel.invokeMethod<String>('getInstallerPackage');
    if (installer == null || installer.isEmpty) return false;
    return installer.toLowerCase().contains('rustore') ||
        installer.toLowerCase().contains('ru.store');
  } on Exception catch (_) {
    return false;
  }
}

bool _isUpdateRequired(String current, String minimum) {
  try {
    final currentParts = current
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final minParts = minimum
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    for (var i = 0; i < 3; i++) {
      final c = i < currentParts.length ? currentParts[i] : 0;
      final m = i < minParts.length ? minParts[i] : 0;
      if (c < m) return true;
      if (c > m) return false;
    }
  } on Exception catch (_) {}
  return false;
}
