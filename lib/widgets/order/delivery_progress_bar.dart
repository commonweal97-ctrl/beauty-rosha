// lib/widgets/order/delivery_progress_bar.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Прогресс доставки заказа (статусы, даты).
class DeliveryProgressBar extends StatelessWidget {
  /// Создаёт прогресс.
  const DeliveryProgressBar({
    required this.status,
    required this.deliveryMethod,
    required this.createdAt,
    super.key,
    this.shippingAt,
    this.waitingAt,
    this.completedAt,
    this.estimatedDeliveryDate,
    this.deliveryTime,
    this.pointAddress,
  });

  /// Статус.
  final String status;

  /// Способ доставки.
  final String deliveryMethod;

  /// Создан.
  final String createdAt;

  /// Отгружен.
  final String? shippingAt;

  /// Ожидает.
  final String? waitingAt;

  /// Завершён.
  final String? completedAt;

  /// Ожидаемая дата.
  final String? estimatedDeliveryDate;

  /// Время доставки.
  final String? deliveryTime;

  /// Адрес ПВЗ.
  final String? pointAddress;

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps();
    final currentIndex = _getCurrentIndex();

    final showEstimated =
        !['ready_pickup', 'completed'].contains(status) &&
        estimatedDeliveryDate != null &&
        estimatedDeliveryDate!.isNotEmpty;

    final deliveryInfo = _buildDeliveryInfo(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Статус доставки',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 24),
          _buildTimeline(context, steps, currentIndex),
          if (deliveryInfo != null) ...[
            const SizedBox(height: 20),
            deliveryInfo,
          ],
          if (showEstimated) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: context.colors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ожидаемая доставка: $estimatedDeliveryDate',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeline(
    BuildContext context,
    List<_StepData> steps,
    int currentIndex,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (index) {
        final step = steps[index];
        final isCompleted = index < currentIndex;
        final isCurrent = index == currentIndex;
        final isLast = index == steps.length - 1;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              children: [
                // Линия + точка
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 2,
                          color: index == 0
                              ? Colors.transparent
                              : (isCompleted || isCurrent
                                    ? context.colors.brand
                                    : context.colors.border),
                        ),
                      ),
                      _buildDot(context, isCompleted, isCurrent),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: isLast
                              ? Colors.transparent
                              : (isCompleted
                                    ? context.colors.brand
                                    : context.colors.border),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  step.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                    color: isCurrent
                        ? context.colors.textPrimary
                        : (isCompleted
                              ? context.colors.textSecondary
                              : context.colors.textDisabled),
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (step.date != null && step.date!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    _shortDate(step.date!),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: context.colors.textMuted,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Короткий формат: «31 окт» (без года и времени).
  /// На вход может прийти: ISO, «2025-10-31 16:41:00», «17 окт 2025», «17 окт».
  String _shortDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    // Пробуем ISO / «yyyy-MM-dd HH:mm:ss»
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      const months = [
        'янв',
        'фев',
        'мар',
        'апр',
        'мая',
        'июн',
        'июл',
        'авг',
        'сен',
        'окт',
        'ноя',
        'дек',
      ];
      return '${parsed.day} ${months[parsed.month - 1]}';
    }
    // Уже «17 окт 2025» → отрезаем год
    final parts = trimmed.split(' ');
    if (parts.length >= 2) {
      return '${parts[0]} ${parts[1]}';
    }
    return trimmed;
  }

  Widget _buildDot(BuildContext context, bool isCompleted, bool isCurrent) {
    final size = isCurrent ? 28.0 : 14.0;
    final color = isCompleted || isCurrent
        ? context.colors.brand
        : context.colors.border;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: context.colors.brand.withValues(alpha: 0.25),
                  spreadRadius: 6,
                ),
              ]
            : null,
      ),
      child: isCurrent
          ? Icon(Icons.check_rounded, size: 18, color: context.colors.surface)
          : null,
    );
  }

  List<_StepData> _buildSteps() {
    switch (deliveryMethod) {
      case 'courier':
        return [
          _StepData('Создан', Icons.receipt_long_outlined, createdAt),
          _StepData('Обработка', Icons.inventory_2_outlined, null),
          _StepData(
            'Курьер в пути',
            Icons.delivery_dining_outlined,
            shippingAt,
          ),
          _StepData('Получен', Icons.check_circle_outline, completedAt),
        ];
      case 'pickup-store':
        return [
          _StepData('Создан', Icons.receipt_long_outlined, createdAt),
          _StepData('Обработка', Icons.inventory_2_outlined, null),
          _StepData('Готов к выдаче', Icons.storefront_outlined, waitingAt),
          _StepData('Получен', Icons.check_circle_outline, completedAt),
        ];
      default:
        return [
          _StepData('Создан', Icons.receipt_long_outlined, createdAt),
          _StepData('Обработка', Icons.inventory_2_outlined, null),
          _StepData('В пути', Icons.local_shipping_outlined, shippingAt),
          _StepData('В ПВЗ', Icons.store_outlined, waitingAt),
          _StepData('Получен', Icons.check_circle_outline, completedAt),
        ];
    }
  }

  Widget? _buildDeliveryInfo(BuildContext context) {
    if (deliveryMethod == 'courier' &&
        deliveryTime != null &&
        deliveryTime!.isNotEmpty) {
      final formatted = deliveryTime!.replaceAll('-', ' до ');
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.colors.brandLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 16,
              color: context.colors.brand,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Доставим с $formatted',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: context.colors.brand,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return null;
  }

  int _getCurrentIndex() {
    final maxIndex = _buildSteps().length - 1;
    switch (status) {
      case 'pending':
      case 'awaiting_payment':
        return 0;
      case 'processing':
        return 1;
      case 'shipping':
        return deliveryMethod == 'courier'
            ? 2
            : (deliveryMethod == 'pickup-store' ? 1 : 2);
      case 'ready_pickup':
        return deliveryMethod == 'pickup-store' ? 2 : 3;
      case 'completed':
        return maxIndex;
      default:
        return 0;
    }
  }
}

class _StepData {
  _StepData(this.label, this.icon, this.date);
  final String label;
  final IconData icon;
  final String? date;
}
