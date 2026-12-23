// lib/widgets/pickup/pickup_list_view.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/pickup_format.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Список ПВЗ (1:1 из pickup_map_screen._buildListView).
class PickupListView extends StatelessWidget {
  /// Создаёт список.
  const PickupListView({
    required this.points,
    required this.total,
    required this.scrollController,
    required this.metaFor,
    required this.onSelect,
    required this.onLoadMore,
    super.key,
  });

  /// Точки (отфильтрованные).
  final List<PickupPoint> points;

  /// Всего найдено.
  final int total;

  /// Контроллер скролла (пагинация).
  final ScrollController scrollController;

  /// Метаданные по провайдеру.
  final ProviderMeta Function(String provider) metaFor;

  /// Выбор точки.
  final void Function(PickupPoint point) onSelect;

  /// Догрузка следующей страницы.
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(
        child: Text(
          'Нет пунктов выдачи',
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification &&
            scrollController.position.pixels >=
                scrollController.position.maxScrollExtent - 300) {
          onLoadMore();
        }
        return false;
      },
      child: Column(
        children: [
          if (total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Найдено: $total',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textMuted,
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: points.length,
              itemBuilder: (_, i) {
                final p = points[i];
                final meta = metaFor(p.provider);
                return GestureDetector(
                  onTap: () => onSelect(p),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.colors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: meta.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: meta.logoAsset.isNotEmpty
                                ? Image.asset(
                                    meta.logoAsset,
                                    width: 28,
                                    height: 28,
                                    errorBuilder: (_, _, _) => Text(
                                      meta.name[0],
                                      style: TextStyle(
                                        color: meta.color,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  )
                                : Text(
                                    meta.name[0],
                                    style: TextStyle(
                                      color: meta.color,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                p.address,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.textMuted,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    formatDeliveryDays(p.deliveryDays),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.brand,
                                    ),
                                  ),
                                  const Spacer(),
                                  Consumer<CurrencyProvider>(
                                    builder: (context, currency, _) {
                                      return p.isFree
                                          ? Text(
                                              'Бесплатно',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: context.colors.success,
                                              ),
                                            )
                                          : context.formatPrice(
                                              p.deliveryCost,
                                              fontSize: 12,
                                              color: context.colors.textPrimary,
                                            );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
