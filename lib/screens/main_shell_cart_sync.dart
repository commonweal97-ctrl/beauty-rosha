// lib/screens/main_shell_cart_sync.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _logTag = 'MainShell';

/// Синхронизирует корзину с сервером при возврате приложения.
Future<void> syncMainShellCartOnResume(BuildContext context) async {
  try {
    final cart = context.read<CartProvider>();
    await cart.syncFromServer();
  } on Exception catch (e) {
    AppLogger.warning(_logTag, 'syncCartOnResume failed', e);
  }
}
