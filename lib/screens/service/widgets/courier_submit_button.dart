import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопка действия курьерской формы (AnimatedSwitcher: «Вызвать курьера» / «Отправить заявку»).
class CourierSubmitButton extends StatelessWidget {
  /// Создаёт кнопку.
  const CourierSubmitButton({
    required this.addressEmpty,
    required this.agreed,
    required this.loading,
    required this.onAddress,
    required this.onSubmit,
    this.disabled = false,
    super.key,
  });

  /// Адрес ещё не выбран (показать «Вызвать курьера»).
  final bool addressEmpty;

  /// Согласие с правилами.
  final bool agreed;

  /// Идёт отправка.
  final bool loading;

  /// Колбэк «Вызвать курьера» (выбор адреса).
  final VoidCallback onAddress;

  /// Колбэк «Отправить заявку».
  final VoidCallback onSubmit;

  /// Дополнительное условие (например, не выбран слот времени).
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
      child: addressEmpty
          ? SizedBox(
              key: const ValueKey('call-courier'),
              width: double.infinity,
              child: GradientButton(
                text: 'Вызвать курьера',
                onPressed: (agreed && !loading) ? onAddress : null,
                isLoading: loading,
                fontSize: 15,
              ),
            )
          : SizedBox(
              key: const ValueKey('send-request'),
              width: double.infinity,
              child: GradientButton(
                text: 'Отправить заявку',
                onPressed: (agreed && !loading && !disabled) ? onSubmit : null,
                isLoading: loading,
                fontSize: 15,
              ),
            ),
    );
  }
}
