// lib/screens/checkout/thank_you/thank_you_view.dart
part of '../thank_you_screen.dart';

extension _ThankYouScreenView on _ThankYouScreenState {
  Widget _buildThankYouView(BuildContext context) {
    final scrollOffset = _scrollController.hasClients
        ? _scrollController.offset.clamp(0.0, 100.0)
        : 0.0;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final totalHeaderHeight = statusBarHeight + 56.0 + 30;

    if (_loading) {
      return Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: const Stack(
          children: [
            SafeArea(child: ThankYouSkeleton()),
            Positioned(top: 0, left: 0, right: 0, child: AppHeader()),
          ],
        ),
      );
    }

    final paymentMethod = _order?['payment_method'] ?? '';
    final paymentStatus = _order?['payment_status'] ?? '';

    final isReallyPaid = paymentStatus == 'paid';
    final isPodeli = paymentMethod == 'podeli';

    String titleText;
    String subtitleText;
    Color iconBgColor;
    Color iconColor;
    IconData iconData;

    if (isReallyPaid) {
      titleText = 'Успешно оплачен';
      subtitleText = 'Ваш заказ успешно оплачен и уже обрабатывается';
      iconBgColor = context.colors.successBg;
      iconColor = context.colors.successText;
      iconData = Icons.check;
    } else if (isPodeli) {
      titleText = 'Ожидание оплаты';
      subtitleText =
          'Подтверждаем оплату через Подели. '
          'Это займёт несколько секунд.';
      iconBgColor = context.colors.warningBg;
      iconColor = context.colors.warningText;
      iconData = Icons.hourglass_top;
    } else if (paymentMethod == 'card') {
      titleText = 'Ожидание оплаты';
      subtitleText = 'Подтверждаем оплату картой. Это займёт несколько секунд.';
      iconBgColor = context.colors.warningBg;
      iconColor = context.colors.warningText;
      iconData = Icons.hourglass_top;
    } else {
      titleText = 'Заказ принят';
      subtitleText = 'Ожидайте подтверждения, оплата при получении';
      iconBgColor = context.colors.infoBg;
      iconColor = context.colors.infoText;
      iconData = Icons.receipt_long;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFFc1163d),
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: totalHeaderHeight),
              child: RefreshIndicator(
                color: context.colors.brand,
                onRefresh: _onRefresh,
                child: ListView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 40, bottom: 120),
                  children: [
                    ThankYouCard(
                      titleText: titleText,
                      subtitleText: subtitleText,
                      iconBgColor: iconBgColor,
                      iconColor: iconColor,
                      iconData: iconData,
                      showContent: _showContent,
                      orderImages: _orderImages,
                    ),
                    if (_upsellsLoading && _upsells.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        ),
                      ),
                    if (_upsells.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      const ThankYouSectionHeader(
                        title: 'С этим товаром покупают',
                      ),
                      ThankYouProductGrid(products: _upsells),
                    ],
                    if (_recsLoading && _recommendations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        ),
                      ),
                    if (_recommendations.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      const ThankYouSectionHeader(
                        title: 'Также будут интересны',
                      ),
                      ThankYouProductGrid(products: _recommendations),
                    ],
                    if (_loadingMore)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: context.colors.brand,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppHeader(scrollOffset: scrollOffset),
            ),
          ],
        ),
      ),
    );
  }
}
