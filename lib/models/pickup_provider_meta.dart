// lib/models/pickup_provider_meta.dart
import 'package:material_ui/material_ui.dart';

/// Метаданные провайдера ПВЗ (название, цвет, логотип).
class ProviderMeta {
  /// Создаёт метаданные.
  const ProviderMeta({
    required this.name,
    required this.color,
    required this.logoAsset,
  });

  /// Название.
  final String name;

  /// Цвет маркера.
  final Color color;

  /// Ассет логотипа.
  final String logoAsset;
}

/// Единый справочник провайдеров ПВЗ (правило 100: одна точка).
const Map<String, ProviderMeta> pickupProviderMeta = {
  'yandex': ProviderMeta(
    name: 'Яндекс',
    color: Color(0xFFFC3F1D),
    logoAsset: 'assets/images/YandexLogo.png',
  ),
  'ozon': ProviderMeta(
    name: 'Ozon',
    color: Color(0xFF005BFF),
    logoAsset: 'assets/images/OzonLogo.png',
  ),
  'cdek': ProviderMeta(
    name: 'СДЭК',
    color: Color(0xFF00A046),
    logoAsset: 'assets/images/CDEKLogo.png',
  ),
  'fivepost': ProviderMeta(
    name: '5Post',
    color: Color(0xFF4CAF50),
    logoAsset: 'assets/images/5postlogo.png',
  ),
  'russian_post': ProviderMeta(
    name: 'Почта',
    color: Color(0xFF2D3192),
    logoAsset: 'assets/images/Pochalogo.png',
  ),
};

/// Возвращает [ProviderMeta] для [provider] или fallback
/// (неизвестный провайдер — «ПВЗ», цвет [fallbackColor]).
ProviderMeta metaFor(String provider, Color fallbackColor) {
  final meta = pickupProviderMeta[provider];
  if (meta == null) {
    return ProviderMeta(name: 'ПВЗ', color: fallbackColor, logoAsset: '');
  }
  return meta;
}
