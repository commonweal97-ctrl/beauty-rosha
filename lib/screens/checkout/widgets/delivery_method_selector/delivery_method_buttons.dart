// lib/screens/checkout/widgets/delivery_method_selector/delivery_method_buttons.dart
part of '../delivery_method_selector.dart';

extension _DeliveryMethodButtons on DeliveryMethodSelector {
  Widget _buildStorePickerButton(
    BuildContext context,
    CheckoutProvider checkout,
  ) {
    return GestureDetector(
      onTap: () async {
        final store = await Navigator.of(context, rootNavigator: true)
            .push<Store>(
              MaterialPageRoute<Store>(
                builder: (_) =>
                    StoreMapScreen(selectedStore: checkout.selectedStore),
              ),
            );
        if (store != null) checkout.setSelectedStore(store);
      },
      child: Container(
        width: double.infinity,
        height: 70,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          image: const DecorationImage(
            image: AssetImage('assets/images/kartaphoto.webp'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.08),
              ],
            ),
          ),
          child: Center(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                checkout.selectedStore != null
                    ? 'Изменить магазин'
                    : 'Выбрать магазин',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPickupPointButton(
    BuildContext context,
    CheckoutProvider checkout,
  ) {
    return GestureDetector(
      onTap: () async {
        final point = await Navigator.of(context, rootNavigator: true)
            .push<PickupPoint>(
              MaterialPageRoute<PickupPoint>(
                builder: (_) => const PickupMapScreen(),
              ),
            );
        if (point != null) {
          checkout
            ..setDeliveryMethod('pickup-point')
            ..setSelectedPickupPoint(point);
        }
      },
      child: Container(
        width: double.infinity,
        height: 70,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          image: const DecorationImage(
            image: AssetImage('assets/images/kartaphoto.webp'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.08),
              ],
            ),
          ),
          child: Center(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                checkout.selectedPickupPoint != null
                    ? 'Изменить пункт выдачи'
                    : 'Выбрать пункт выдачи',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreServices(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.surfaceAlt),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Дополнительные услуги в данной точке:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildServiceItem(
            context,
            'assets/icons/repair-svgrepo-com.svg',
            'Ремонт оборудования',
            'Починка и обслуживание ногтевого оборудования',
          ),
          const SizedBox(height: 10),
          _buildServiceItem(
            context,
            'assets/icons/scissors-tool-cut-separate-svgrepo-com.svg',
            'Заточка инструмента',
            'Профессиональная заточка инструментов',
          ),
          const SizedBox(height: 10),
          _buildServiceItem(
            context,
            'assets/icons/nail-polish-svgrepo-com.svg',
            'Маникюр & Педикюр',
            'Профессиональные услуги маникюра и педикюра',
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(
    BuildContext context,
    String iconPath,
    String title,
    String desc,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SvgPicture.asset(
          iconPath,
          width: 18,
          height: 18,
          colorFilter: ColorFilter.mode(
            context.colors.textPrimary,
            BlendMode.srcIn,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(fontSize: 12, color: context.colors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryOption(
    BuildContext context, {
    required bool isSelected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? context.colors.brand : context.colors.border,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(14),
          color: isSelected
              ? context.colors.brandLight
              : context.colors.surface,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? context.colors.surface
                    : context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: context.colors.brand, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
