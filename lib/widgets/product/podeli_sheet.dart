// lib/widgets/product/podeli_sheet.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/image_cache.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:material_ui/material_ui.dart';

/// Шит «Подели» (кредит/рассрочка, деньги).
class PodeliSheet extends StatelessWidget {
  /// Создаёт шит.
  const PodeliSheet({
    required this.price,
    super.key,
    this.productImage,
    this.podeli,
  });

  /// Цена товара, RUB.
  final double price;

  /// Изображение товара.
  final String? productImage;

  /// SSOT: график Подели с сервера (installments) + лимит.
  final Map<String, dynamic>? podeli;

  /// Платёж с сервера (installments.amount). Нет — 0 (fallback удалён).
  double get _monthlyPayment {
    final ins = podeli?['installments'];
    if (ins is Map && ins['amount'] is num) {
      return (ins['amount'] as num).toDouble();
    }
    return 0;
  }

  /// Футер виджета (SSOT: widget.footer), fallback — «раз в 2 недели».
  String get _footerText {
    final w = podeli?['widget'];
    final f = w is Map ? w['footer'] : null;
    if (f is String && f.isNotEmpty) return f;
    return 'Каждые 2 недели';
  }

  /// Лимит Подели (SSOT: limit), fallback — 30000.
  int get _limit {
    final l = podeli?['limit'];
    if (l is num) return l.toInt();
    return 30000;
  }

  /// FAQ с сервера (SSOT: widget.faq), fallback — константы.
  List<(String, String)> get _faqItems {
    final w = podeli?['widget'];
    final raw = w is Map ? w['faq'] : null;
    if (raw is List && raw.isNotEmpty) {
      final out = <(String, String)>[];
      for (final e in raw) {
        if (e is Map && e['q'] is String && e['a'] is String) {
          out.add((e['q'] as String, e['a'] as String));
        }
      }
      if (out.isNotEmpty) return out;
    }
    return [
      (_faqQ1, _faqA1),
      (_faqQ2, _faqA2),
      (_faqQ3, _faqA3),
      (_faqQ4, _faqA4),
      (_faqQ5, _faqA5),
      (_faqQ6, _faqA6),
      (_faqQ7, _faqA7),
      (_faqQ8, _faqA8),
    ];
  }

  /// Показывает шит.
  static void show(
    BuildContext context, {
    required double price,
    String? productImage,
    Map<String, dynamic>? podeli,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          PodeliSheet(price: price, productImage: productImage, podeli: podeli),
    );
  }

  // FAQ / feature texts (вынесены из длинных строк, level 9).
  static const _faqQ1 = 'Как оплатить частями?';
  static const _faqA1 =
      'При оформлении заказа выберите способ оплаты «Подели». '
      'Сумма заказа разделится на 4 равных платежа. '
      'Первый платёж спишется сразу, остальные — каждые 2 недели.';
  static const _faqQ2 = 'Это кредит или рассрочка?';
  static const _faqA2 =
      'Нет. Это сервис оплаты частями без процентов и переплат. '
      'Вы платите ровно столько, сколько стоит товар.';
  static const _faqQ3 = 'Что нужно для оформления?';
  static const _faqA3 =
      'Только паспортные данные и подтверждение через Госуслуги. '
      'Весь процесс занимает пару минут прямо при оформлении заказа.';
  static const _faqQ4 = 'Можно ли оплатить досрочно?';
  static const _faqA4 =
      'Да, вы можете погасить оставшиеся платежи досрочно '
      'в любой момент в личном кабинете Подели.';
  static const _faqQ5 = 'Что если я захочу вернуть товар?';
  static const _faqA5 =
      'Возврат оформляется как обычно — через магазин. '
      'Деньги вернутся от сервиса Подели с учётом уже внесённых платежей.';
  static const _faqQ6 = 'Есть ли ограничения по сумме?';
  static const _faqA6 =
      'Максимальная сумма заказа для оплаты частями — 30 000 ₽. '
      'Минимальная сумма не ограничена.';
  static const _faqQ7 = 'Как отслеживать график платежей?';
  static const _faqA7 =
      'График и статус платежей доступен в личном кабинете Подели. '
      'Также вы получите уведомления перед каждым списанием.';
  static const _faqQ8 = 'Какие способы оплаты принимаете?';
  static const _faqA8 =
      'Оплата частями доступна только при оплате картой. '
      'Наложенным платежом или по счёту — недоступна.';

  static const _condition1 =
      'Подробный график платежей можно увидеть при оплате';
  static const _feature1 =
      'Никаких скрытых комиссий — это регулируется федеральным законом';
  static const _feature2 =
      'Может понадобиться подтверждение через Госуслуги и короткая анкета';
  static const _feature3 =
      'Платежи будут списываться сами — или можно внести их досрочно';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: ColoredBox(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    // Полоска на скругленном фоне
                    Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: context.colors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: EdgeInsets.zero,
                        children: [
                          // 🔥 Блок 1: Заголовок и условия
                          Container(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            color: context.colors.surface,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'Частями ',
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .colors
                                                      .textPrimary,
                                                ),
                                              ),
                                              context.formatPrice(
                                                _monthlyPayment,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    context.colors.textPrimary,
                                              ),
                                              Text(
                                                ' x 4',
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .colors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.colors.success
                                                  .withValues(alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Без переплат',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: context.colors.success,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (productImage != null) ...[
                                      const SizedBox(width: 8),
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            child: AppCachedImage(
                                              imageUrl: productImage!,
                                              width: 56,
                                              height: 74,
                                              memCacheWidth: imageCacheSize(
                                                context,
                                                size: 80,
                                              ),
                                              memCacheHeight: imageCacheSize(
                                                context,
                                                size: 110,
                                              ),
                                              fit: BoxFit.cover,
                                              placeholder: (_, _) => Container(
                                                width: 56,
                                                height: 74,
                                                color:
                                                    context.colors.surfaceAlt,
                                              ),
                                              errorWidget: (_, _, _) =>
                                                  Container(
                                                    width: 56,
                                                    height: 74,
                                                    color: context
                                                        .colors
                                                        .surfaceAlt,
                                                  ),
                                            ),
                                          ),
                                          Positioned(
                                            left: -10,
                                            top: 6,
                                            child: Transform.rotate(
                                              angle: 0.5,
                                              child: Image.asset(
                                                'assets/payment/logo_podeli.png',
                                                width: 20,
                                                height: 20,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildConditionRow(
                                  context,
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: context.formatPricePlain(
                                            _monthlyPayment,
                                          ),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                        TextSpan(
                                          text: ' первый платёж',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _buildConditionRow(
                                  context,
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Дальше 3 платежа по ',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                        TextSpan(
                                          text: context.formatPricePlain(
                                            _monthlyPayment,
                                          ),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 32,
                                    top: 2,
                                  ),
                                  child: Text(
                                    _footerText,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _buildConditionRow(
                                  context,
                                  const Text(_condition1),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // 🔥 Блок 2: Почему это удобно
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Почему это удобно',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildFeatureCard(
                                  context,
                                  icon: Icons.money_off,
                                  title: 'Переплата 0 ₽',
                                  subtitle: _feature1,
                                ),
                                _buildFeatureCard(
                                  context,
                                  icon: Icons.flash_on,
                                  title: 'Оформление за пару шагов',
                                  subtitle: _feature2,
                                ),
                                _buildFeatureCard(
                                  context,
                                  icon: Icons.schedule,
                                  title: 'Досрочно или по графику',
                                  subtitle: _feature3,
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.success.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Можно оплатить частями до $_limit ₽',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: context.colors.success,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // 🔥 Блок 3: Вопросы и ответы
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Частые вопросы',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ..._faqItems.map(
                                  (f) => _buildFaqItem(context, f.$1, f.$2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 12,
                        bottom: 12 + MediaQuery.of(context).padding.bottom,
                      ),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        border: Border(
                          top: BorderSide(color: context.colors.border),
                        ),
                      ),
                      child: GradientButton(
                        text: 'К оформлению',
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildConditionRow(BuildContext context, Widget text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 20,
          color: context.colors.success,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 14,
              color: context.colors.textPrimary,
              height: 1.4,
            ),
            child: text,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: context.colors.textMuted),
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
                    fontSize: 12,
                    color: context.colors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    return Material(
      color: Colors.transparent,
      child: Theme(
        data: ThemeData(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          title: Text(
            question,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          trailing: Icon(
            Icons.keyboard_arrow_down,
            color: context.colors.textMuted,
          ),
          children: [
            Text(
              answer,
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
