// lib/models/assistant_message.dart
// Модели ответа ассистента «Аля AI» (SSOT — сервер: /api/assistant/*).
// Контракт: FLUTTER.md §2.18 (POST /api/assistant/chat, GET /api/assistant/history).

/// Товар в ответе ассистента (карточка).
class AssistantProduct {
  /// Создаёт [AssistantProduct].
  const AssistantProduct({
    required this.id,
    required this.name,
    required this.slug,
    this.price,
    this.salePrice,
    this.mainImage,
    this.brand,
  });

  /// Фабрика из JSON (товар из products[]).
  factory AssistantProduct.fromJson(Map<String, dynamic> json) {
    return AssistantProduct(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble(),
      salePrice: (json['sale_price'] as num?)?.toDouble(),
      mainImage: json['main_image']?.toString(),
      brand: json['brand']?.toString(),
    );
  }

  /// ID товара.
  final int id;

  /// Название.
  final String name;

  /// URL-slug.
  final String slug;

  /// Цена (обычная).
  final double? price;

  /// Цена со скидкой.
  final double? salePrice;

  /// Главная картинка (путь/URL).
  final String? mainImage;

  /// Бренд.
  final String? brand;

  /// Цена для отображения (sale_price ?? price).
  double get displayPrice => salePrice ?? price ?? 0;
}

/// Сообщение чата ассистента.
class AssistantMessage {
  /// Создаёт [AssistantMessage].
  const AssistantMessage({
    required this.role,
    required this.text,
    this.products = const [],
    this.searchUrl,
  });

  /// Фабрика из JSON (сообщение из messages[]).
  factory AssistantMessage.fromJson(Map<String, dynamic> json) {
    final rawProducts = json['products'];
    final products = <AssistantProduct>[];
    if (rawProducts is List) {
      for (final p in rawProducts) {
        if (p is Map<String, dynamic>) {
          products.add(AssistantProduct.fromJson(p));
        }
      }
    }
    return AssistantMessage(
      role: json['role']?.toString() == 'user' ? 'user' : 'assistant',
      text: json['message']?.toString() ?? '',
      products: products,
      searchUrl: json['search_url']?.toString(),
    );
  }

  /// Роль: user / assistant.
  final String role;

  /// Текст.
  final String text;

  /// Товары (карточки).
  final List<AssistantProduct> products;

  /// Ссылка «посмотреть все» (/search?...).
  final String? searchUrl;

  /// Это сообщение пользователя?
  bool get isUser => role == 'user';
}
