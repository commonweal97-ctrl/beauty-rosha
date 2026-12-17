// test/models/product_detail_test.dart
//
// Контракт GET /api/products/detail (FLUTTER.md 2.2):
// fromJson получает data, читает data.product; cross_sells/reviews — из data.
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. data.product -> поля из product', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 42,
        'name': 'Товар',
        'slug': 'tovar',
        'price': 1000,
        'stock': 5,
        'brand': 'Murena',
      },
    });
    expect(d.id, 42);
    expect(d.name, 'Товар');
    expect(d.slug, 'tovar');
    expect(d.price, 1000);
    expect(d.stock, 5);
    expect(d.brand, 'Murena');
  });

  test('2. fallback: без product -> поля из корня', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'id': 7,
      'name': 'X',
      'slug': 'x',
      'price': 100,
      'stock': 1,
    });
    expect(d.id, 7);
    expect(d.name, 'X');
  });

  test('3. cross_sells из data (корень)', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 1, 'price': 100, 'stock': 1},
      'cross_sells': <dynamic>[
        <String, dynamic>{
          'id': 10,
          'name': 'A',
          'slug': 'a',
          'price': 200,
          'stock': 2,
        },
      ],
    });
    expect(d.crossSells.length, 1);
    expect(d.crossSells.first.id, 10);
  });

  test('4. upsells из data', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 1, 'price': 100, 'stock': 1},
      'upsells': <dynamic>[
        <String, dynamic>{
          'id': 20,
          'name': 'U',
          'slug': 'u',
          'price': 50,
          'stock': 1,
        },
      ],
    });
    expect(d.upsells.length, 1);
    expect(d.upsells.first.id, 20);
  });

  test('5. variants + variant_group из product', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 1,
        'price': 100,
        'stock': 1,
        'variant_group': 'color',
        'variants': <dynamic>[
          <String, dynamic>{
            'id': 2,
            'label': 'Red',
            'price': 100,
            'stock': 1,
            'slug': 'red',
            'name': 'Red',
          },
        ],
      },
    });
    expect(d.variantGroup, 'color');
    expect(d.variants.length, 1);
    expect(d.variants.first.label, 'Red');
  });

  test('6. reviews из data', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 1, 'price': 100, 'stock': 1},
      'reviews': <dynamic>[
        <String, dynamic>{
          'id': 5,
          'rating': 5,
          'user_name': 'Иван',
          'created_at': '2026-12-01',
        },
      ],
    });
    expect(d.reviews.length, 1);
    expect(d.reviews.first.rating, 5);
    expect(d.reviews.first.firstName, 'Иван');
  });

  test('7. badges по id товара', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 42, 'price': 100, 'stock': 1},
      'badges': <String, dynamic>{
        '42': <String, dynamic>{'text': 'Хит', 'color': '#ff0000'},
      },
    });
    expect(d.badge?.text, 'Хит');
    expect(d.badge?.color, '#ff0000');
  });

  test('8. delivery из data', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 1, 'price': 100, 'stock': 1},
      'delivery': <String, dynamic>{
        'title': 'Курьер',
        'subtitle': '1-2 дня',
        'city': 'Москва',
        'providers': <dynamic>['cdek'],
      },
    });
    expect(d.delivery, isNotNull);
    expect(d.delivery?.title, 'Курьер');
    expect(d.delivery?.city, 'Москва');
    expect(d.delivery?.providers, <String>['cdek']);
  });

  test('9. gallery JSON-строкой -> List', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 1,
        'price': 100,
        'stock': 1,
        'gallery': '["a.webp","b.webp"]',
      },
    });
    expect(d.gallery, <String>['a.webp', 'b.webp']);
  });

  test('10. video_url относительный -> baseUrl + path', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 1,
        'price': 100,
        'stock': 1,
        'video_url': 'v.mp4',
      },
    });
    expect(d.videoUrl, '${ApiConfig.baseUrl}/v.mp4');
  });

  test('11. purchased/already_rated/question_count из data', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{'id': 1, 'price': 100, 'stock': 1},
      'purchased': true,
      'already_rated': true,
      'question_count': 3,
    });
    expect(d.purchased, isTrue);
    expect(d.alreadyRated, isTrue);
    expect(d.questionCount, 3);
  });

  test('12. hasSale/effectivePrice/salePercent с сервера', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 1,
        'price': 1000,
        'sale_price': 800,
        'discount_percent': 25,
        'stock': 1,
      },
    });
    expect(d.hasSale, isTrue);
    expect(d.effectivePrice, 800);
    expect(d.discountPercent, 25);
    expect(d.salePercent, 25);
  });

  test('13. без discount_percent -> salePercent 0 (fallback убран)', () {
    final d = ProductDetail.fromJson(<String, dynamic>{
      'product': <String, dynamic>{
        'id': 1,
        'price': 1000,
        'sale_price': 800,
        'stock': 1,
      },
    });
    expect(d.hasSale, isTrue);
    expect(d.discountPercent, isNull);
    expect(d.salePercent, 0);
  });

  test('14. ProductCrossSell: discount_percent с сервера -> salePercent', () {
    final c = ProductCrossSell.fromJson(<String, dynamic>{
      'id': 7,
      'name': 'Кросс',
      'slug': 'kross',
      'price': 1000,
      'sale_price': 750,
      'discount_percent': 25,
      'stock': 2,
    });
    expect(c.serverDiscountPercent, 25);
    expect(c.salePercent, 25);
  });

  test('15. ProductCrossSell: без discount_percent -> salePercent 0', () {
    final c = ProductCrossSell.fromJson(<String, dynamic>{
      'id': 7,
      'name': 'Кросс',
      'slug': 'kross',
      'price': 1000,
      'sale_price': 750,
      'stock': 2,
    });
    expect(c.serverDiscountPercent, isNull);
    expect(c.salePercent, 0);
  });
}
