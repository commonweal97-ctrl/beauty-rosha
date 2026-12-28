// lib/widgets/product/podeli_sheet.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:beauty_rosha/widgets/product/podeli/podeli_benefits_block.dart';
import 'package:beauty_rosha/widgets/product/podeli/podeli_faq_block.dart';
import 'package:beauty_rosha/widgets/product/podeli/podeli_faq_content.dart';
import 'package:beauty_rosha/widgets/product/podeli/podeli_header_block.dart';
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
  List<(String, String)> get _faqItems => podeliFaqItems(podeli);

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
                          PodeliHeaderBlock(
                            monthlyPayment: _monthlyPayment,
                            footerText: _footerText,
                            productImage: productImage,
                          ),

                          const SizedBox(height: 8),

                          // 🔥 Блок 2: Почему это удобно
                          PodeliBenefitsBlock(limit: _limit),

                          const SizedBox(height: 8),

                          // 🔥 Блок 3: Вопросы и ответы
                          PodeliFaqBlock(items: _faqItems),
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
}
