import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

const _logTag = 'SecurityScreen';

InputDecoration _inputDecoration(BuildContext context, String hint) =>
    InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.colors.textMuted),
      filled: true,
      fillColor: context.colors.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: context.colors.brand, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );

/// Показывает шторку смены или установки пароля.
Future<void> showSecurityPasswordSheet({
  required BuildContext context,
  required bool hasPassword,
  required VoidCallback onPasswordSet,
}) {
  final currentController = TextEditingController();
  final newController = TextEditingController();
  final confirmController = TextEditingController();
  String? error;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              hasPassword ? 'Смена пароля' : 'Установка пароля',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            if (hasPassword)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: currentController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 16),
                  decoration: _inputDecoration(context, 'Текущий пароль'),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: newController,
                obscureText: true,
                style: const TextStyle(fontSize: 16),
                decoration: _inputDecoration(context, 'Новый пароль'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: confirmController,
                obscureText: true,
                style: const TextStyle(fontSize: 16),
                decoration: _inputDecoration(context, 'Повторите пароль'),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  final newPass = newController.text.trim();
                  if (newPass.length < 6) {
                    setSheetState(() => error = 'Минимум 6 символов');
                    return;
                  }
                  if (newPass != confirmController.text.trim()) {
                    setSheetState(() => error = 'Пароли не совпадают');
                    return;
                  }

                  final result =
                      await ApiService.post('/api/security/change-password', {
                        'current_password': currentController.text,
                        'new_password': newPass,
                      });

                  if (result.isFailure) {
                    AppLogger.warning(
                      _logTag,
                      'change-password failed: '
                      '${result.errorOrNull?.message}',
                    );
                    setSheetState(
                      () => error =
                          result.errorOrNull?.userMessage ??
                          'Ошибка соединения',
                    );
                    return;
                  }

                  onPasswordSet();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.brand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Сохранить',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}
