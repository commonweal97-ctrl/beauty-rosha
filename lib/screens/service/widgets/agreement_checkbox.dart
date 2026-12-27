import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Чекбокс согласия с правилами + ссылка на политику конфиденциальности.
class AgreementCheckbox extends StatelessWidget {
  /// Создаёт чекбокс.
  const AgreementCheckbox({
    required this.agreed,
    required this.onChanged,
    super.key,
  });

  /// Отмечено ли согласие.
  final bool agreed;

  /// Колбэк изменения.
  final ValueChanged<bool> onChanged;

  Future<void> _openPrivacy() async {
    final uri = Uri.parse('https://бьютироща.рф/privacy');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Checkbox(
            value: agreed,
            onChanged: (v) => onChanged(v ?? false),
            activeColor: context.colors.brand,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: _openPrivacy,
            child: Text.rich(
              TextSpan(
                text:
                    'Согласен с правилами '
                    'и условиями '
                    'забора '
                    'и доставки инструмента, '
                    'а также ',
                style: TextStyle(fontSize: 12, color: context.colors.textMuted),
                children: [
                  TextSpan(
                    text: 'политикой конфиденциальности.',
                    style: TextStyle(fontSize: 12, color: context.colors.brand),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
