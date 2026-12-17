// test/models/product_test.dart
//
// Контракт GET /api/products/detail (FLUTTER.md 2.2): Product.fromJson
// читает поля id, name, slug, sku, stock, main_image, ..., badges, sale_date_*.
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. все поля из FLUTTER.md 2.2', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 42,
      'name': 'Товар',
      'slug': 'tovar',
      'sku': 'SKU-1',
      'stock': 7,
      'main_image': 'main.webp',
      'main_image_card': 'main_card.webp',
      'main_image_detail': 'main_detail.webp',
      'main_image_thumb': 'main_thumb.webp',
      'main_image_original': 'main_original.webp',
      'brand': 'Murena',
      'average_rating': 4.5,
      'review_count': 10,
      'price': 1000,
      'sale_price': 800,
      'card_price': 750,
    });
    expect(p.id, 42);
    expect(p.name, 'Товар');
    expect(p.slug, 'tovar');
    expect(p.sku, 'SKU-1');
    expect(p.stock, 7);
    expect(p.mainImage, 'main.webp');
    expect(p.mainImageCard, 'main_card.webp');
    expect(p.mainImageDetail, 'main_detail.webp');
    expect(p.mainImageThumb, 'main_thumb.webp');
    expect(p.mainImageOriginal, 'main_original.webp');
    expect(p.brand, 'Murena');
    expect(p.averageRating, 4.5);
    expect(p.reviewCount, 10);
    expect(p.price, 1000);
    expect(p.salePrice, 800);
    expect(p.cardPrice, 750);
  });

  test('2. badge fallback из badges.text (Ozon-fix)', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'badges': <String, dynamic>{'text': 'Хит', 'color': '#ff0000'},
    });
    expect(p.badge?.text, 'Хит');
    expect(p.badge?.color, '#ff0000');
  });

  test('3. badges SSOT приоритетнее строки badge', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'badge': 'Sale',
      'badges': <String, dynamic>{'text': 'Хит'},
    });
    expect(p.badge?.text, 'Хит');
  });

  test('4. video_url: относительный -> baseUrl + path', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'video_url': 'video.mp4',
    });
    expect(p.videoUrl, '${ApiConfig.baseUrl}/video.mp4');
  });

  test('5. video_url: http -> как есть', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'video_url': 'https://cdn.example.com/v.mp4',
    });
    expect(p.videoUrl, 'https://cdn.example.com/v.mp4');
  });

  test('6. attributes: JSON-строка -> Map', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'attributes': '{"color":"red","size":"M"}',
    });
    expect(p.attributes, isNotNull);
    expect(p.attributes?['color'], 'red');
    expect(p.attributes?['size'], 'M');
  });

  test('7. attributes: битый JSON -> null (не падает)', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'attributes': '{not-json',
    });
    expect(p.attributes, isNull);
  });

  test('8. gallery: List -> List<String>, пустое -> []', () {
    final p1 = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'gallery': <dynamic>['a.webp', 'b.webp'],
    });
    expect(p1.gallery, <String>['a.webp', 'b.webp']);

    final p2 = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
    });
    expect(p2.gallery, isEmpty);
  });

  test('9. sale_date_from/to: ISO-строка -> DateTime', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
      'sale_date_from': '2026-12-01T00:00:00',
      'sale_date_to': '2026-12-31T23:59:59',
    });
    expect(p.saleDateFrom, DateTime.parse('2026-12-01T00:00:00'));
    expect(p.saleDateTo, DateTime.parse('2026-12-31T23:59:59'));
  });

  test('10. salePercent: discount_percent с сервера (SSOT)', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 1000,
      'sale_price': 750,
      'discount_percent': 25,
      'stock': 1,
    });
    expect(p.hasSale, isTrue);
    expect(p.discountPercent, 25);
    expect(p.salePercent, 25);
  });

  test('11. salePercent: без discount_percent -> 0 (fallback убран)', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 1000,
      'sale_price': 750,
      'stock': 1,
    });
    expect(p.hasSale, isTrue);
    expect(p.discountPercent, isNull);
    expect(p.salePercent, 0);
  });

  test('12. salePercent: без sale_price -> 0', () {
    final p = Product.fromJson(<String, dynamic>{
      'id': 1,
      'name': 'X',
      'slug': 'x',
      'price': 1000,
      'stock': 1,
    });
    expect(p.hasSale, isFalse);
    expect(p.salePercent, 0);
  });
}
