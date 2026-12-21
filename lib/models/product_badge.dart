// lib/models/product_badge.dart

/// Бейдж товара (промо/новинка) — единый VO (SSOT).
/// Источник на бэкенде: ProductFormatter::loadBadges →
/// badges {text, color, type}.
class ProductBadge {
  /// Создаёт бейдж.
  const ProductBadge({
    required this.text,
    this.color,
    this.type,
    this.icon = '',
    this.badgeType = '',
  });

  /// Парсит бейдж из объекта `badges` товара или из карты `{pid: badge}`.
  ///
  /// - `badges` = `{text, color, type}` (списки: каталог, поиск, рекомендации);
  /// - `badges` = `{pid: {text, color, type}}` (детальная карточка `/detail`),
  ///   тогда нужен [productId].
  static ProductBadge? resolve(dynamic badges, {int? productId}) {
    if (badges == null) return null;
    Map<String, dynamic>? b;
    if (badges is Map) {
      if (productId != null && badges.containsKey(productId.toString())) {
        final entry = badges[productId.toString()];
        if (entry is Map) b = Map<String, dynamic>.from(entry);
      } else if (badges.containsKey('text') || badges.containsKey('title')) {
        b = Map<String, dynamic>.from(badges);
      }
    }
    if (b == null) return null;
    final text = (b['text'] ?? b['title'] ?? '').toString();
    if (text.isEmpty) return null;
    return ProductBadge(
      text: text,
      color: b['color']?.toString(),
      type: b['type']?.toString(),
      icon: (b['icon'] ?? '').toString(),
      badgeType: (b['badge_type'] ?? b['type'] ?? '').toString(),
    );
  }

  /// Текст бейджа.
  final String text;

  /// Цвет (hex, напр. `#4CAF50`).
  final String? color;

  /// Тип (`new` / `sale` / …).
  final String? type;

  /// Inline SVG-иконка (из API `badges.icon`).
  final String icon;

  /// Универсальный тип (`new` / `sale` / `good_price` / `promo`).
  final String badgeType;

  /// JSON для кэша/передачи.
  Map<String, dynamic> toJson() => {
        'text': text,
        'color': color,
        'type': type,
        'icon': icon,
        'badge_type': badgeType,
      };
}
