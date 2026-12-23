import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/screens/profile/profile_widgets.dart';
import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Бонусы + карта/QR» (SSOT, с состоянием загрузки).
///
/// При [isLoading] рисует форму реальной карты: красный градиент бренда
/// + скелетоны внутри (число/«бонусов»/«сгорают») + скелетон QR-плитки.
/// При `!isLoading` показывает переданные [bonusText]/[expiringText]
/// и [cardChild] (активная/неактивная карта).
class BonusAndCardBlock extends StatelessWidget {
  /// Создаёт [BonusAndCardBlock].
  const BonusAndCardBlock({
    required this.isLoading,
    required this.bonusText,
    required this.expiringText,
    required this.cardChild,
    required this.onTapBonus,
    required this.onTapCard,
    this.expiringVisible = true,
    super.key,
  });

  /// Загрузка (скелетон вместо данных).
  final bool isLoading;

  /// Число бонусов (строка, напр. «90»).
  final String bonusText;

  /// Текст «сгорают …» (пусто — плашка скрыта).
  final String expiringText;

  /// Активная/неактивная карта (QR) — при `!isLoading`.
  final Widget cardChild;

  /// Тап по карте бонусов.
  final VoidCallback onTapBonus;

  /// Тап по карте/QR.
  final VoidCallback onTapCard;

  /// Показывать ли плашку «сгорают» (при `!isLoading`).
  final bool expiringVisible;

  @override
  Widget build(BuildContext context) {
    final brand = context.colors.brand;
    final brandDark = context.colors.brandDark;
    final surface = context.colors.surface;
    final border = context.colors.border;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: isLoading ? null : onTapBonus,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [brand, brandDark],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: brand.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: BonusLogoIcon(size: 32),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Бонусы',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (isLoading) ...[
                        const SkeletonBox(
                          width: 80,
                          height: 28,
                          borderRadius: 6,
                          baseColor: Color(0x59FFFFFF),
                          highlightColor: Color(0x26FFFFFF),
                        ),
                        const SizedBox(height: 4),
                        const SkeletonBox(
                          width: 70,
                          height: 12,
                          borderRadius: 4,
                          baseColor: Color(0x59FFFFFF),
                          highlightColor: Color(0x26FFFFFF),
                        ),
                      ] else ...[
                        Text(
                          bonusText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'бонусов',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (isLoading)
                        const SkeletonBox(
                          width: 120,
                          height: 22,
                          baseColor: Color(0x59FFFFFF),
                          highlightColor: Color(0x26FFFFFF),
                        )
                      else if (expiringVisible && expiringText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.local_fire_department,
                                size: 14,
                                color: Color(0xFFFF6B00),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  expiringText,
                                  style: TextStyle(
                                    // Плашка намеренно белая — текст всегда
                                    // тёмный, независимо от темы.
                                    color: context.colors.onWhite,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: isLoading ? null : onTapCard,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(20),
                    border: isLoading
                        ? Border.all(color: border, width: 1.5)
                        : null,
                  ),
                  child: Center(
                    child: isLoading
                        ? const SkeletonBox(
                            width: 136,
                            height: 136,
                            borderRadius: 12,
                          )
                        : cardChild,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Сетка 2×2 карточек статистики.
class StatsGrid extends StatelessWidget {
  /// Создаёт [StatsGrid].
  const StatsGrid({
    required this.isLoading,
    required this.wishlistCount,
    required this.toRateCount,
    required this.purchasesCount,
    required this.waitlistCount,
    required this.onTapWishlist,
    required this.onTapToRate,
    required this.onTapPurchases,
    required this.onTapWaitlist,
    super.key,
  });

  /// Загрузка.
  final bool isLoading;

  /// Счётчик избранных.
  final int wishlistCount;

  /// Счётчик «Ждут оценки».
  final int toRateCount;

  /// Счётчик покупок.
  final int purchasesCount;

  /// Счётчик листа ожидания.
  final int waitlistCount;

  /// Тап «Избранные».
  final VoidCallback onTapWishlist;

  /// Тап «Ждут оценки».
  final VoidCallback onTapToRate;

  /// Тап «Куплено».
  final VoidCallback onTapPurchases;

  /// Тап «Лист ожидания».
  final VoidCallback onTapWaitlist;

  @override
  Widget build(BuildContext context) {
    final brand = context.colors.brand;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ProfileTabCard(
                  customIcon: CustomPaint(
                    size: const Size(28, 25),
                    painter: HeartPainter(color: brand),
                  ),
                  count: wishlistCount,
                  label: 'Избранные',
                  isLoading: isLoading,
                  onTap: onTapWishlist,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ProfileTabCard(
                  customIcon: CustomPaint(
                    size: const Size(28, 26),
                    painter: StarPainter(color: brand),
                  ),
                  count: toRateCount,
                  label: 'Ждут оценки',
                  isLoading: isLoading,
                  onTap: onTapToRate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ProfileTabCard(
                  customIcon: CustomPaint(
                    size: const Size(24, 24),
                    painter: PurchasesIconPainter(color: brand),
                  ),
                  count: purchasesCount,
                  label: 'Куплено',
                  isLoading: isLoading,
                  onTap: onTapPurchases,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ProfileTabCard(
                  customIcon: CustomPaint(
                    size: const Size(28, 28),
                    painter: WaitlistIconPainter(color: brand),
                  ),
                  count: waitlistCount,
                  label: 'Лист ожидания',
                  isLoading: isLoading,
                  onTap: onTapWaitlist,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Меню профиля (список пунктов, SSOT).
///
/// При [isLoading] заголовки пунктов — реальные, подзаголовки — скелетон.
class MenuSection extends StatelessWidget {
  /// Создаёт [MenuSection].
  const MenuSection({
    required this.isLoading,
    required this.wishlistCount,
    required this.waitlistCount,
    required this.waitlistInStock,
    required this.favoriteBrandsSubtitle,
    required this.onTapOrders,
    required this.onTapOfflinePurchases,
    required this.onTapPurchases,
    required this.onTapWishlist,
    required this.onTapWaitlist,
    required this.onTapFavoriteBrands,
    required this.onTapReviews,
    super.key,
  });

  /// Загрузка.
  final bool isLoading;

  /// Счётчик избранных.
  final int wishlistCount;

  /// Счётчик листа ожидания.
  final int waitlistCount;

  /// Сколько в наличии.
  final int waitlistInStock;

  /// Подзаголовок «Любимые бренды».
  final String favoriteBrandsSubtitle;

  /// Тап «Заказы».
  final VoidCallback onTapOrders;

  /// Тап «Офлайн покупки».
  final VoidCallback onTapOfflinePurchases;

  /// Тап «Купленные товары».
  final VoidCallback onTapPurchases;

  /// Тап «Избранное».
  final VoidCallback onTapWishlist;

  /// Тап «Лист ожидания».
  final VoidCallback onTapWaitlist;

  /// Тап «Любимые бренды».
  final VoidCallback onTapFavoriteBrands;

  /// Тап «Отзывы и вопросы».
  final VoidCallback onTapReviews;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          ProfileMenuItem(title: 'Заказы', onTap: onTapOrders),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Офлайн покупки',
            subtitle: 'Покупки в магазине',
            subtitleLoading: isLoading,
            onTap: onTapOfflinePurchases,
          ),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Купленные товары',
            subtitle: 'Все купленные товары в одном месте',
            subtitleLoading: isLoading,
            onTap: onTapPurchases,
          ),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Избранное',
            subtitle: '$wishlistCount ${itemsWord(wishlistCount)}',
            subtitleLoading: isLoading,
            onTap: onTapWishlist,
          ),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Лист ожидания',
            subtitle: '$waitlistInStock из $waitlistCount в наличии',
            subtitleLoading: isLoading,
            onTap: onTapWaitlist,
          ),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Любимые бренды',
            subtitle: favoriteBrandsSubtitle,
            subtitleLoading: isLoading,
            onTap: onTapFavoriteBrands,
          ),
          const ProfileDivider(),
          ProfileMenuItem(
            title: 'Отзывы и вопросы',
            subtitle: 'Делитесь мнением и узнайте о товарах',
            subtitleLoading: isLoading,
            onTap: onTapReviews,
          ),
        ],
      ),
    ),
  );
}
