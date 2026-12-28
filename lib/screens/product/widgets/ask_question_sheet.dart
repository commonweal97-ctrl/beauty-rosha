import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _logTag = 'ProductQuestionsScreen';

/// Показывает форму вопроса о товаре (с проверкой авторизации).
Future<void> showAskProductQuestionSheet({
  required BuildContext context,
  required int productId,
  required String productName,
  required VoidCallback onQuestionSent,
}) {
  final auth = context.read<AuthProvider>();
  if (!auth.isLoggedIn) {
    MainShell.push<void>(context, const LoginScreen());
    return Future<void>.value();
  }

  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (ctx) {
      /// 🔥 Берём viewInsets из внешнего MediaQuery, чтобы клавиатура
      /// корректно поднимала шторку и не перекрывала поле ввода.
      final viewInsets = MediaQuery.viewInsetsOf(ctx);

      return AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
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
                    'Задать вопрос',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    productName,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: controller,
                    maxLines: 5,
                    minLines: 3,
                    autofocus: true,
                    textInputAction: TextInputAction.newline,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Введите вопрос';
                      }
                      if (value.trim().length < 10) {
                        return 'Вопрос должен быть не короче 10 символов';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Напишите ваш вопрос о товаре...',
                      hintStyle: TextStyle(
                        color: context.colors.textMuted,
                        fontSize: 15,
                      ),
                      filled: true,
                      fillColor: context.colors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;

                      final result =
                          await ApiService.post('/api/questions/ask', {
                            'product_id': productId,
                            'question': controller.text.trim(),
                          });

                      if (!ctx.mounted) return;

                      if (result.isFailure) {
                        AppLogger.warning(
                          _logTag,
                          'ask question failed: '
                          '${result.errorOrNull?.message}',
                        );
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                result.errorOrNull?.userMessage ?? 'Ошибка',
                              ),
                              backgroundColor: ctx.colors.error,
                            ),
                          );
                        }
                        return;
                      }

                      Navigator.pop(ctx);
                      onQuestionSent();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Отправить',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
