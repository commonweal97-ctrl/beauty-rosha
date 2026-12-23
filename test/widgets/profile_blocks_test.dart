import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/widgets/profile_blocks.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets(
    'BonusAndCardBlock: isLoading -> красный градиент + SkeletonBox',
    (tester) async {
      await tester.pumpWidget(
        pumpApp(
          BonusAndCardBlock(
            isLoading: true,
            bonusText: '90',
            expiringText: '',
            cardChild: const SizedBox.shrink(),
            onTapBonus: () {},
            onTapCard: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Красный градиент бренда (реальная карта-форма, не серое пятно)
      final redCard = find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        if (d is! BoxDecoration) return false;
        final g = d.gradient;
        if (g is! LinearGradient) return false;
        return g.colors.length == 2 &&
            g.colors.first == AppColors.light.brand &&
            g.colors.last == AppColors.light.brandDark;
      });
      expect(redCard, findsOneWidget);
      // Внутри — скелетоны (число/бонусов/сгорают)
      expect(find.byType(SkeletonBox), findsWidgets);
      // Число «90» не показано (скелетон)
      expect(find.text('90'), findsNothing);
    },
  );

  testWidgets(
    'BonusAndCardBlock: dark — плашка «скоро сгорят» читаема (тёмный текст)',
    (tester) async {
      await tester.pumpWidget(
        pumpApp(
          BonusAndCardBlock(
            isLoading: false,
            bonusText: '90',
            expiringText: 'Сгорит 100 бонусов',
            cardChild: const SizedBox.shrink(),
            onTapBonus: () {},
            onTapCard: () {},
          ),
          colors: AppColors.dark,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Сгорит 100 бонусов'), findsOneWidget);
      final text = tester.widget<Text>(find.text('Сгорит 100 бонусов'));
      // Белая плашка намеренная → текст всегда тёмный, не белый из dark.
      expect(text.style?.color, AppColors.dark.onWhite);
      expect(text.style?.color, isNot(AppColors.dark.textPrimary));
    },
  );

  testWidgets('StatsGrid: isLoading -> подписи есть, чисел нет', (
    tester,
  ) async {
    await tester.pumpWidget(
      pumpApp(
        StatsGrid(
          isLoading: true,
          wishlistCount: 5,
          toRateCount: 7,
          purchasesCount: 9,
          waitlistCount: 11,
          onTapWishlist: () {},
          onTapToRate: () {},
          onTapPurchases: () {},
          onTapWaitlist: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Избранные'), findsOneWidget);
    expect(find.text('Ждут оценки'), findsOneWidget);
    expect(find.text('Куплено'), findsOneWidget);
    expect(find.text('Лист ожидания'), findsOneWidget);
    // Числа — скелетоны (не текст)
    expect(find.text('5'), findsNothing);
    expect(find.byType(SkeletonBox), findsNWidgets(4));
  });

  testWidgets('MenuSection: isLoading -> пункты есть, subtitle-скелетон', (
    tester,
  ) async {
    await tester.pumpWidget(
      pumpApp(
        MenuSection(
          isLoading: true,
          wishlistCount: 5,
          waitlistCount: 11,
          waitlistInStock: 2,
          favoriteBrandsSubtitle: '3 бренда',
          onTapOrders: () {},
          onTapOfflinePurchases: () {},
          onTapPurchases: () {},
          onTapWishlist: () {},
          onTapWaitlist: () {},
          onTapFavoriteBrands: () {},
          onTapReviews: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Заказы'), findsOneWidget);
    expect(find.text('Избранное'), findsOneWidget);
    expect(find.text('Лист ожидания'), findsOneWidget);
    expect(find.text('Отзывы и вопросы'), findsOneWidget);
    // subtitle-скелетоны есть
    expect(find.byType(SkeletonBox), findsWidgets);
  });
}
