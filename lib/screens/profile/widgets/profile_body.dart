// lib/screens/profile/widgets/profile_body.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/screens/profile/profile_banner.dart';
import 'package:beauty_rosha/screens/profile/widgets/logout_button.dart';
import 'package:beauty_rosha/screens/profile/widgets/profile_blocks.dart';
import 'package:beauty_rosha/screens/profile/widgets/recently_viewed.dart';
import 'package:beauty_rosha/screens/profile/widgets/viewed_products_row.dart';
import 'package:beauty_rosha/widgets/order_preview.dart';
import 'package:material_ui/material_ui.dart';

/// Основное содержимое профиля в скролле.
class ProfileBody extends StatelessWidget {
  /// Создаёт содержимое профиля.
  const ProfileBody({
    required this.statusBarHeight,
    required this.isLoading,
    required this.bonusText,
    required this.expiringText,
    required this.expiringVisible,
    required this.cardChild,
    required this.orderPreviewKey,
    required this.wishlistCount,
    required this.toRateCount,
    required this.purchasesCount,
    required this.waitlistCount,
    required this.waitlistInStock,
    required this.favoriteBrandsSubtitle,
    required this.bannerUrl,
    required this.bannerLinkUrl,
    required this.bannerLoading,
    required this.bannerImageReady,
    required this.viewedProducts,
    required this.viewedPageController,
    required this.recommendationProducts,
    required this.recommendationLoading,
    required this.recommendationHasMore,
    required this.onTapBonus,
    required this.onTapCard,
    required this.onTapWishlist,
    required this.onTapToRate,
    required this.onTapPurchases,
    required this.onTapWaitlist,
    required this.onTapOrders,
    required this.onTapOfflinePurchases,
    required this.onTapFavoriteBrands,
    required this.onTapReviews,
    required this.onViewedAllTap,
    required this.onViewedPanDown,
    required this.onBannerTap,
    super.key,
  });

  /// Высота статус-бара.
  final double statusBarHeight;

  /// Идёт загрузка профиля.
  final bool isLoading;

  /// Текст бонусов.
  final String bonusText;

  /// Текст сгорания бонусов.
  final String expiringText;

  /// Показывать ли срок сгорания.
  final bool expiringVisible;

  /// QR-карта.
  final Widget cardChild;

  /// Ключ блока активного заказа.
  final GlobalKey<OrderPreviewState> orderPreviewKey;

  /// Количество в избранном.
  final int wishlistCount;

  /// Количество товаров к оценке.
  final int toRateCount;

  /// Количество покупок.
  final int purchasesCount;

  /// Количество в листе ожидания.
  final int waitlistCount;

  /// Количество позиций листа ожидания в наличии.
  final int waitlistInStock;

  /// Подпись избранных брендов.
  final String favoriteBrandsSubtitle;

  /// URL баннера.
  final String? bannerUrl;

  /// Ссылка баннера.
  final String? bannerLinkUrl;

  /// Загрузка баннера.
  final bool bannerLoading;

  /// Картинка баннера готова.
  final bool bannerImageReady;

  /// Просмотренные товары.
  final List<Product> viewedProducts;

  /// Контроллер карусели просмотренных.
  final PageController? viewedPageController;

  /// Рекомендации.
  final List<Product> recommendationProducts;

  /// Загрузка рекомендаций.
  final bool recommendationLoading;

  /// Есть ли ещё рекомендации.
  final bool recommendationHasMore;

  /// Тап по бонусам.
  final VoidCallback onTapBonus;

  /// Тап по карте.
  final VoidCallback onTapCard;

  /// Тап по избранному.
  final VoidCallback onTapWishlist;

  /// Тап по «Оценить».
  final VoidCallback onTapToRate;

  /// Тап по покупкам.
  final VoidCallback onTapPurchases;

  /// Тап по листу ожидания.
  final VoidCallback onTapWaitlist;

  /// Тап по заказам.
  final VoidCallback onTapOrders;

  /// Тап по офлайн-покупкам.
  final VoidCallback onTapOfflinePurchases;

  /// Тап по любимым брендам.
  final VoidCallback onTapFavoriteBrands;

  /// Тап по отзывам.
  final VoidCallback onTapReviews;

  /// Тап «Все» у просмотренных.
  final VoidCallback onViewedAllTap;

  /// Касание карусели просмотренных.
  final VoidCallback onViewedPanDown;

  /// Тап по баннеру.
  final VoidCallback onBannerTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: statusBarHeight + 72),
        const SizedBox(height: 12),
        BonusAndCardBlock(
          isLoading: isLoading,
          bonusText: bonusText,
          expiringText: expiringText,
          expiringVisible: expiringVisible,
          cardChild: cardChild,
          onTapBonus: onTapBonus,
          onTapCard: onTapCard,
        ),
        const SizedBox(height: 12),
        OrderPreview(key: orderPreviewKey),
        const SizedBox(height: 12),
        StatsGrid(
          isLoading: isLoading,
          wishlistCount: wishlistCount,
          toRateCount: toRateCount,
          purchasesCount: purchasesCount,
          waitlistCount: waitlistCount,
          onTapWishlist: onTapWishlist,
          onTapToRate: onTapToRate,
          onTapPurchases: onTapPurchases,
          onTapWaitlist: onTapWaitlist,
        ),
        const SizedBox(height: 16),
        ProfileBanner(
          bannerUrl: bannerUrl,
          linkUrl: bannerLinkUrl,
          isLoading: bannerLoading,
          imageReady: bannerImageReady,
          onTap: onBannerTap,
        ),
        const SizedBox(height: 16),
        MenuSection(
          isLoading: isLoading,
          wishlistCount: wishlistCount,
          waitlistCount: waitlistCount,
          waitlistInStock: waitlistInStock,
          favoriteBrandsSubtitle: favoriteBrandsSubtitle,
          onTapOrders: onTapOrders,
          onTapOfflinePurchases: onTapOfflinePurchases,
          onTapPurchases: onTapPurchases,
          onTapWishlist: onTapWishlist,
          onTapWaitlist: onTapWaitlist,
          onTapFavoriteBrands: onTapFavoriteBrands,
          onTapReviews: onTapReviews,
        ),
        const SizedBox(height: 20),
        ViewedProductsRow(
          products: viewedProducts,
          pageController: viewedPageController,
          onAllTap: onViewedAllTap,
          onPanDown: onViewedPanDown,
        ),
        const SizedBox(height: 20),
        const LogoutButton(),
        const SizedBox(height: 20),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Text(
                  'Подобрали для вас',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              RecentlyViewed(
                products: recommendationProducts,
                isLoading: recommendationLoading,
                hasMore: recommendationHasMore,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
