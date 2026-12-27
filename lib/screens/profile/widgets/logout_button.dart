import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Кнопка «Выйти» (logout + переход на экран входа).
class LogoutButton extends StatelessWidget {
  /// Создаёт кнопку.
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          key: const ValueKey('profile_logout'),
          onPressed: () async {
            await context.read<AuthProvider>().logout();
            if (!context.mounted) return;
            unawaited(
              MainShell.pushAndRemoveUntil<void>(
                context,
                const LoginScreen(),
                keepRoot: true,
              ),
            );
          },
          child: Text(
            'Выйти',
            style: TextStyle(color: context.colors.textMuted, fontSize: 17),
          ),
        ),
      ),
    );
  }
}
