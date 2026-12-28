// lib/widgets/product/product_detail_body.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_questions_screen.dart';
import 'package:beauty_rosha/screens/product/product_reviews_screen.dart';
import 'package:beauty_rosha/widgets/product/also_products_grid.dart';
import 'package:beauty_rosha/widgets/product/podeli_banner.dart';
import 'package:beauty_rosha/widgets/product/product_cross_sells.dart';
import 'package:beauty_rosha/widgets/product/product_delivery_estimate.dart';
import 'package:beauty_rosha/widgets/product/product_detail_app_bar.dart';
import 'package:beauty_rosha/widgets/product/product_gallery.dart';
import 'package:beauty_rosha/widgets/product/product_price_block.dart';
import 'package:beauty_rosha/widgets/product/product_rating_section.dart';
import 'package:beauty_rosha/widgets/product/product_tabs_header.dart';
import 'package:beauty_rosha/widgets/product/product_variant_buttons.dart';
import 'package:beauty_rosha/widgets/product/upsells_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Тело экрана товара: контент, шапка, состояния загрузки и ошибки.
class ProductDetailBody extends StatelessWidget {
  /// Создаёт тело экрана товара.
  const ProductDetailBody({
    required this.loading,
    required this.error,
    required this.product,
    required this.scrollController,
    required this.headerOpacity,
    required this.showAlsoTab,
    required this.tabsHeaderKey,
    required this.alsoProducts,
    required this.alsoLoading,
    required this.crossSells,
    required this.currentSlug,
    required this.onRetry,
    required this.onLoadAlso,
    required this.onTabChanged,
    required this.onProductTap,
    required this.onAboutTap,
    required this.onBrandTap,
    required this.onBack,
    required this.onToggleWishlist,
    required this.onShare,
    super.key,
  });

  /// Идёт первичная загрузка.
  final bool loading;

  /// Текст ошибки.
  final String? error;

  /// Загруженный товар.
  final ProductDetail? product;

  /// Контроллер скролла экрана.
  final ScrollController scrollController;

  /// Прозрачность шапки (0–1).
  final double headerOpacity;

  /// Активна ли вкладка «Смотрите также».
  final bool showAlsoTab;

  /// Ключ заголовка вкладок (для расчёта скрытия нижней панели).
  final Key tabsHeaderKey;

  /// Товары «Смотрите также».
  final List<Product> alsoProducts;

  /// Идёт ли догрузка рекомендаций.
  final bool alsoLoading;

  /// Кросс-селлы (с якорным товаром первым).
  final List<ProductCrossSell> crossSells;

  /// Текущий slug товара.
  final String currentSlug;

  /// Повторить загрузку.
  final VoidCallback onRetry;

  /// Загрузить ещё рекомендации.
  final VoidCallback onLoadAlso;

  /// Смена вкладки рекомендаций.
  final ValueChanged<bool> onTabChanged;

  /// Переход на другой товар (вариант/кросс-селл).
  final ValueChanged<String> onProductTap;

  /// Открыть «О товаре».
  final VoidCallback onAboutTap;

  /// Переход в каталог бренда.
  final ValueChanged<String> onBrandTap;

  /// Назад.
  final VoidCallback onBack;

  /// Переключить избранное.
  final VoidCallback onToggleWishlist;

  /// Поделиться товаром.
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }
    if (error != null || product == null) {
      return _ErrorView(error: error, onRetry: onRetry);
    }

    final loadedProduct = product!;
    final inWishlist = context.watch<WishlistProvider>().isInWishlist(
      loadedProduct.id,
    );

    return Stack(
      children: [
        AnimatedOpacity(
          opacity: 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: CustomScrollView(
            controller: scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(
                      height: (MediaQuery.of(context).padding.top - 8).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              ProductGallery(
                                images: loadedProduct.allImagesDetail,
                                heroTag: 'product_${loadedProduct.id}',
                                videoUrl: loadedProduct.videoUrl,
                                badge: loadedProduct.badge,
                              ),
                              ProductPriceBlock(product: loadedProduct),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              if (loadedProduct.variants.length >= 2)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 4),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ProductVariantButtons(
                      variants: loadedProduct.variants,
                      currentId: loadedProduct.id,
                      onSelect: (v) => onProductTap(v.slug),
                    ),
                  ),
                ),
              if (crossSells.isNotEmpty)
                SliverToBoxAdapter(
                  child: ProductCrossSells(
                    crossSells: crossSells,
                    currentSlug: currentSlug,
                    onTap: onProductTap,
                  ),
                ),
              if (loadedProduct.podeli?['available'] == true)
                SliverToBoxAdapter(
                  child: PodeliBanner(
                    // Podeli — от суммы платежа (деньги, не стимул):
                    // effective, не primary.
                    price: loadedProduct.effectivePrice,
                    podeli: loadedProduct.podeli,
                    productImage: loadedProduct.imageUrlCard,
                  ),
                ),

              /// 🔥 Тап по карточке рейтинга → экран отзывов.
              /// 🔥 Тап по карточке вопросов → экран вопросов.
              SliverToBoxAdapter(
                child: ProductRatingSection(
                  product: loadedProduct,
                  reviewPhotos: loadedProduct.reviewPhotos,
                  onReviewsTap: () => MainShell.push<void>(
                    context,
                    ProductReviewsScreen(
                      productId: loadedProduct.id,
                      productName: loadedProduct.name,
                      initialReviewCount: loadedProduct.reviewCount,
                      averageRating: loadedProduct.averageRating,
                    ),
                  ),
                  onQuestionsTap: () => MainShell.push<void>(
                    context,
                    ProductQuestionsScreen(
                      productId: loadedProduct.id,
                      productName: loadedProduct.name,
                      initialQuestionCount: loadedProduct.questionCount,
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ProductDeliveryEstimate(
                    delivery: loadedProduct.delivery,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _DescriptionCard(
                  product: loadedProduct,
                  onBrandTap: onBrandTap,
                  onAboutTap: onAboutTap,
                ),
              ),
              ProductTabsHeader(
                showAlsoTab: showAlsoTab,
                headerKey: tabsHeaderKey,
                onChanged: onTabChanged,
              ),
              if (showAlsoTab)
                AlsoProductsGrid(
                  products: alsoProducts,
                  loading: alsoLoading,
                  onNeedLoad: onLoadAlso,
                )
              else
                UpsellsGrid(upsells: loadedProduct.upsells),
              const SliverToBoxAdapter(child: SizedBox(height: 180)),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ProductDetailAppBar(
            headerOpacity: headerOpacity,
            product: loadedProduct,
            inWishlist: inWishlist,
            onBack: onBack,
            onToggleWishlist: onToggleWishlist,
            onShare: onShare,
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: context.colors.border),
          const SizedBox(height: 16),
          Text(
            error ?? 'Товар не найден',
            style: TextStyle(fontSize: 16, color: context.colors.textMuted),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colors.brand,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Повторить'),
          ),
        ],
      ),
    );
  }
}

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({
    required this.product,
    required this.onBrandTap,
    required this.onAboutTap,
  });

  final ProductDetail product;
  final ValueChanged<String> onBrandTap;
  final VoidCallback onAboutTap;

  String? _shortDescription(String? html) {
    if (html == null) return null;
    final text = html.replaceAll(RegExp('<[^>]+>'), '');
    final cut = text.length > 120 ? text.substring(0, 120) : text;
    return '$cut...';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.brand != null)
            GestureDetector(
              onTap: () => onBrandTap(product.brand!),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  product.brand!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          Text(
            product.name,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: context.colors.textPrimary,
            ),
          ),
          if (product.description != null &&
              product.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              product.description!.replaceAll(RegExp('<[^>]+>'), '').length >
                      120
                  ? (_shortDescription(product.description) ?? '')
                  : product.description!.replaceAll(RegExp('<[^>]+>'), ''),
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: onAboutTap,
              child: Text(
                'О товаре',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.colors.brand,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
