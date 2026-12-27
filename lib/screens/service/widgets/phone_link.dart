import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ссылка «Или позвоните: +7 …» (tel:).
class PhoneLink extends StatelessWidget {
  /// Создаёт ссылку.
  const PhoneLink({required this.phone, required this.phoneLink, super.key});

  /// Отображаемый номер.
  final String phone;

  /// Номер для tel: (без форматирования).
  final String phoneLink;

  Future<void> _call() async {
    final url = Uri.parse('tel:$phoneLink');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: _call,
        child: Text.rich(
          TextSpan(
            text: 'Или позвоните: ',
            style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            children: [
              TextSpan(
                text: phone,
                style: TextStyle(
                  color: context.colors.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
