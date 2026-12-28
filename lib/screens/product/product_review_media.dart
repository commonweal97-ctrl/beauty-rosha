// lib/screens/product/product_review_media.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/widgets/product/fullscreen_media_viewer.dart';
import 'package:material_ui/material_ui.dart';

/// Строит абсолютный URL медиа отзыва.
String reviewImageUrl(String url) {
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

/// Возвращает имя автора отзыва (первое слово).
String formatReviewUserName(String? fullName) {
  if (fullName == null || fullName.isEmpty) return 'Аноним';

  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return 'Аноним';

  return parts[0];
}

/// Собирает медиа всех отзывов для полноэкранного просмотра.
List<FullscreenMediaItem> buildReviewMediaItems(
  List<Map<String, dynamic>> reviews,
) {
  final items = <FullscreenMediaItem>[];

  for (final review in reviews) {
    final userName = formatReviewUserName(review['user_name']?.toString());
    final rating = asInt(review['rating']) ?? 5;
    final photos = review['photos'] is List
        ? asList<String>(review['photos']) ?? <String>[]
        : <String>[];
    final video = review['video']?.toString();
    final preview = review['video_preview']?.toString();
    final productImage = review['product_image']?.toString();
    final productName = review['product_name']?.toString();
    final productPriceRaw = review['product_price'];
    final productSalePriceRaw = review['product_sale_price'];
    final productCardPriceRaw = review['product_card_price'];

    final productPrice = productPriceRaw is num
        ? productPriceRaw.toDouble()
        : double.tryParse(productPriceRaw?.toString() ?? '');
    final productSalePrice = productSalePriceRaw is num
        ? productSalePriceRaw.toDouble()
        : double.tryParse(productSalePriceRaw?.toString() ?? '');
    final productCardPrice = productCardPriceRaw is num
        ? productCardPriceRaw.toDouble()
        : double.tryParse(productCardPriceRaw?.toString() ?? '');

    final pros = review['pros']?.toString() ?? '';
    final cons = review['cons']?.toString() ?? '';
    final text = review['text']?.toString() ?? '';

    final commentParts = <String>[];
    if (pros.isNotEmpty) {
      commentParts.add('Достоинства: $pros');
    }
    if (cons.isNotEmpty) {
      commentParts.add('Недостатки: $cons');
    }
    if (text.isNotEmpty) {
      commentParts.add(text);
    }
    final comment = commentParts.join('\n');

    if (video != null && video.isNotEmpty) {
      items.add(
        FullscreenMediaItem(
          mediaUrl: video,
          isVideo: true,
          videoPreview: preview,
          userName: userName,
          comment: comment,
          rating: asInt(rating) ?? 0,
          productImage: productImage,
          productName: productName,
          productPrice: productPrice,
          productSalePrice: productSalePrice,
          productCardPrice: productCardPrice,
        ),
      );
    }

    for (final photo in photos) {
      items.add(
        FullscreenMediaItem(
          mediaUrl: asString(photo) ?? '',
          isVideo: false,
          userName: userName,
          comment: comment,
          rating: rating,
          productImage: productImage,
          productName: productName,
          productPrice: productPrice,
          productSalePrice: productSalePrice,
          productCardPrice: productCardPrice,
        ),
      );
    }
  }

  return items;
}

/// Открывает полноэкранный просмотр медиа отзывов.
void openReviewMedia(
  BuildContext context,
  List<Map<String, dynamic>> reviews,
  String mediaUrl, {
  required bool isVideo,
}) {
  final items = buildReviewMediaItems(reviews);
  if (items.isEmpty) return;

  var initialIndex = items.indexWhere((item) => item.mediaUrl == mediaUrl);
  if (initialIndex < 0) initialIndex = 0;

  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          FullscreenMediaViewer(items: items, initialIndex: initialIndex),
    ),
  );
}
