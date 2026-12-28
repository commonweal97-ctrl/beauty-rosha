import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка управления паролем в настройках безопасности.
class SecurityPasswordCard extends StatelessWidget {
  /// Создаёт карточку пароля.
  const SecurityPasswordCard({
    required this.hasPassword,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  /// Установлен ли пароль.
  final bool hasPassword;

  /// Открывает смену/установку пароля.
  final VoidCallback onEdit;

  /// Удаляет пароль.
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Пароль',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Пароль'),
            subtitle: Text(
              hasPassword ? '✓ Установлен' : 'Не установлен',
              style: TextStyle(
                fontSize: 13,
                color: hasPassword
                    ? context.colors.success
                    : context.colors.textMuted,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: onEdit,
                  child: Text(
                    hasPassword ? 'Сменить' : 'Установить',
                    style: TextStyle(color: context.colors.brand),
                  ),
                ),
                if (hasPassword)
                  TextButton(
                    onPressed: onDelete,
                    child: const Text(
                      'Удалить',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
