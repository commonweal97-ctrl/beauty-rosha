// lib/widgets/product/podeli_banner.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/widgets/product/podeli_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Баннер «Подели» (оплата частями).
class PodeliBanner extends StatelessWidget {
  /// Создаёт [PodeliBanner].
  const PodeliBanner({
    required this.price,
    super.key,
    this.productImage,
    this.podeli,
  });

  /// Цена товара.
  final double price;

  /// Картинка товара (для превью).
  final String? productImage;

  /// SSOT: график Подели с сервера (installments) + лимит.
  final Map<String, dynamic>? podeli;

  /// Платёж с сервера (installments.amount). Нет — баннер скрыт.
  double? get _monthlyPayment {
    final ins = podeli?['installments'];
    if (ins is Map && ins['amount'] is num) {
      return (ins['amount'] as num).toDouble();
    }
    return null;
  }

  /// Виджет-конфиг с сервера (SSOT: title/subtitle/icon).
  Map<String, dynamic>? get _widget {
    final w = podeli?['widget'];
    return w is Map ? Map<String, dynamic>.from(w) : null;
  }

  String get _title {
    final t = _widget?['title'];
    return t is String && t.isNotEmpty ? t : 'Подели на 4 платежа';
  }

  String get _subtitle {
    final t = _widget?['subtitle'];
    return t is String && t.isNotEmpty ? t : 'Без переплат, первый платёж ';
  }

  /// URL иконки с сервера (SSOT). Нет — fallback на asset.
  String? get _iconUrl {
    final u = _widget?['icon_url'];
    if (u is String && u.isNotEmpty) {
      return u.startsWith('http') ? u : '${ApiConfig.baseUrl}$u';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final monthly = _monthlyPayment;
    if (monthly == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () {
        PodeliSheet.show(
          context,
          price: price,
          productImage: productImage,
          podeli: podeli,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              // Иконка Подели
              if (_iconUrl != null)
                AppCachedImage(
                  imageUrl: _iconUrl!,
                  width: 28,
                  height: 28,
                  errorWidget: (_, __, ___) => Image.asset(
                    'assets/payment/logo_podeli.png',
                    width: 28,
                    height: 28,
                  ),
                )
              else
                Image.asset(
                  'assets/payment/logo_podeli.png',
                  width: 28,
                  height: 28,
                ),
              const SizedBox(width: 12),
              // Текст
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${_subtitle.trim()} ',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textMuted,
                            ),
                          ),
                          TextSpan(
                            text: context.formatPricePlain(monthly),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // 🔥 Стрелка по центру справа
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.chevron_right,
                  color: context.colors.textMuted,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
