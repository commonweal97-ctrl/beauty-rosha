import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка магазина в деталях офлайн-покупки.
class OfflinePurchaseShopCard extends StatelessWidget {
  /// Создаёт карточку магазина.
  const OfflinePurchaseShopCard({
    required this.shopName,
    required this.shopAddress,
    required this.onCallPhone,
    super.key,
  });

  /// Название магазина.
  final String shopName;

  /// Адрес магазина.
  final String shopAddress;

  /// Позвонить по номеру.
  final void Function(String) onCallPhone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              shopName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              shopAddress,
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const _InfoRow(
                    label: 'График',
                    value:
                        'Будни: 10:00–19:00\n'
                        'Выходные: 10:00–18:00',
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => onCallPhone('+79208447732'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Телефон',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 16,
                              color: context.colors.brand,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '+7 (920) 844-77-32',
                              style: TextStyle(
                                fontSize: 14,
                                color: context.colors.brand,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
