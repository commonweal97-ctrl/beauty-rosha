import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/image_cache.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Блок 1 шита «Подели»: заголовок, изображение товара и условия платежей.
class PodeliHeaderBlock extends StatelessWidget {
  /// Создаёт блок заголовка и условий.
  const PodeliHeaderBlock({
    required this.monthlyPayment,
    required this.footerText,
    super.key,
    this.productImage,
  });

  /// Ежемесячный (раз в 2 недели) платёж.
  final double monthlyPayment;

  /// Текст под графиком платежей.
  final String footerText;

  /// Изображение товара.
  final String? productImage;

  static const _condition1 =
      'Подробный график платежей можно увидеть при оплате';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      color: context.colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Частями ',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        context.formatPrice(
                          monthlyPayment,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                        Text(
                          ' x 4',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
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
                        color: context.colors.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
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
                      borderRadius: BorderRadius.circular(10),
                      child: AppCachedImage(
                        imageUrl: productImage!,
                        width: 56,
                        height: 74,
                        memCacheWidth: imageCacheSize(context, size: 80),
                        memCacheHeight: imageCacheSize(context, size: 110),
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          width: 56,
                          height: 74,
                          color: context.colors.surfaceAlt,
                        ),
                        errorWidget: (_, _, _) => Container(
                          width: 56,
                          height: 74,
                          color: context.colors.surfaceAlt,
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
                    text: context.formatPricePlain(monthlyPayment),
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
                    text: context.formatPricePlain(monthlyPayment),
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
            padding: const EdgeInsets.only(left: 32, top: 2),
            child: Text(
              footerText,
              style: TextStyle(fontSize: 12, color: context.colors.textMuted),
            ),
          ),
          const SizedBox(height: 10),
          _buildConditionRow(context, const Text(_condition1)),
        ],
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
}
