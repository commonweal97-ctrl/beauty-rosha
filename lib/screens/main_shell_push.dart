// lib/screens/main_shell_push.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/push_permission_service.dart';
import 'package:beauty_rosha/widgets/push_permission_dialog.dart';
import 'package:material_ui/material_ui.dart';

const _logTag = 'MainShell';

/// Проверяет разрешение на push после возврата из настроек.
Future<void> checkMainShellPushPermissionAfterSettings() async {
  try {
    final status = await PushPermissionService.getAuthorizationStatus();

    if (status == PushPermissionStatus.authorized ||
        status == PushPermissionStatus.provisional) {
      await PushPermissionService.setPermissionGranted(value: true);
    }
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'checkPushPermission failed', e);
  }
}

/// Показывает диалог запроса push-разрешения при необходимости.
Future<void> checkAndShowMainShellPushDialog(BuildContext context) async {
  try {
    final shouldShow = await PushPermissionService.shouldShowDialog();

    if (shouldShow && context.mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 800));

      if (!context.mounted) return;

      final result = await showGeneralDialog<PushDialogResult>(
        context: context,
        barrierLabel: 'PushPermissionDialog',
        barrierColor: Colors.transparent,
        transitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) {
          return const PushPermissionDialog();
        },
      );

      if (result == PushDialogResult.enable && context.mounted) {
        await PushPermissionService.openAppSettings();
      }
    }
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'checkAndShowPushDialog failed', e);
  }
}
