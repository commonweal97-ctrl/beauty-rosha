// lib/screens/checkout/widgets/delivery_method_selector/delivery_method_options.dart
part of '../delivery_method_selector.dart';

extension _DeliveryMethodOptions on DeliveryMethodSelector {
  Widget _buildSwitcher(BuildContext context, CheckoutProvider checkout) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => checkout.setDeliveryMethod('pickup-store'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: checkout.deliveryMethod == 'pickup-store'
                      ? context.colors.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: checkout.deliveryMethod == 'pickup-store'
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: const Text(
                  'Самовывоз',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => checkout.setDeliveryMethod('courier'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: checkout.deliveryMethod == 'courier'
                      ? context.colors.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: checkout.deliveryMethod == 'courier'
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: const Text(
                  'Курьером',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickupOptions(
    CheckoutProvider checkout,
    BuildContext context,
    bool hasPickupPoint,
  ) {
    final methods = _resolveMethods(context, city);
    final hasStore = methods.contains('pickup-store');

    return Column(
      children: [
        // 🔥 Показываем "Забрать из магазина" только если доступен
        if (hasStore)
          _buildDeliveryOption(
            context,
            isSelected: checkout.deliveryMethod == 'pickup-store',
            icon: Icons.store_outlined,
            title: 'Забрать из магазина',
            subtitle: checkout.selectedStore != null
                ? checkout.selectedStore!.name
                : 'Бесплатно',
            onTap: () => checkout.setDeliveryMethod('pickup-store'),
          ),

        if (hasPickupPoint) ...[
          if (hasStore) const SizedBox(height: 8),
          _buildDeliveryOption(
            context,
            isSelected: checkout.deliveryMethod == 'pickup-point',
            icon: Icons.location_on_outlined,
            title: 'Из пункта выдачи',
            subtitle: checkout.selectedPickupPoint != null
                ? checkout.selectedPickupPoint!.name
                : 'от 2 дней',
            onTap: () => checkout.setDeliveryMethod('pickup-point'),
          ),
        ],

        const SizedBox(height: 8),

        if (hasStore && checkout.deliveryMethod == 'pickup-store') ...[
          _buildStorePickerButton(context, checkout),
          if (checkout.selectedStore != null) _buildStoreServices(context),
        ],

        if (hasPickupPoint && checkout.deliveryMethod == 'pickup-point') ...[
          _buildPickupPointButton(context, checkout),
          if (checkout.selectedPickupPoint != null) ...[
            const SizedBox(height: 12),
            _buildSelectedPickupInfo(checkout.selectedPickupPoint!),
          ],
        ],
      ],
    );
  }

  Widget _buildSelectedPickupInfo(PickupPoint point) {
    final meta = pickupProviderMeta[point.provider];

    return Consumer<CheckoutProvider>(
      builder: (context, checkout, _) {
        final actualPoint = checkout.selectedPickupPoint ?? point;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.colors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (meta?.color ?? context.colors.textMuted)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Image.asset(
                        meta?.logoAsset ?? '',
                        width: 28,
                        height: 28,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.location_on,
                          color: meta?.color ?? context.colors.textMuted,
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
                          actualPoint.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          actualPoint.address,
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textMuted,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Срок',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textMuted,
                          ),
                        ),
                        Text(
                          _formatDeliveryDays(actualPoint.deliveryDays),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.colors.brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Стоимость',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textMuted,
                          ),
                        ),
                        if (actualPoint.isFree)
                          Text(
                            'Бесплатно',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.colors.successText,
                            ),
                          )
                        else
                          context.formatPrice(
                            actualPoint.deliveryCost,
                            fontSize: 13,
                            color: context.colors.textPrimary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
