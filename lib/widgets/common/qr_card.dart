import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Единая карточка QR-кода Б-карты.
///
/// Стиль QR (форма модулей, цвет, подложка) — в одном месте.
/// Состояние (`isActive`) управляет цветом модулей и замком.
class QrCard extends StatelessWidget {
  /// Создаёт [QrCard].
  const QrCard({
    required this.data,
    super.key,
    this.isActive = true,
    this.size = 120,
    this.padding = 8,
    this.borderRadius = 12,
    this.showLock = true,
  });

  /// Данные QR (номер карты или '0000').
  final String data;

  /// Активна ли карта (цвет модулей + замок).
  final bool isActive;

  /// Размер QR (без подложки).
  final double size;

  /// Внутренний отступ подложки.
  final double padding;

  /// Скругление подложки.
  final double borderRadius;

  /// Показывать замок при `isActive == false`.
  final bool showLock;

  @override
  Widget build(BuildContext context) {
    final moduleColor = isActive
        ? const Color(0xFF1A1A1A)
        : const Color(0xFF9E9E9E);

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: QrImageView(
            data: data,
            size: size,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
            eyeStyle: QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: moduleColor,
            ),
            dataModuleStyle: QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: moduleColor,
            ),
          ),
        ),
        if (!isActive && showLock)
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: context.colors.textMuted,
            ),
          ),
      ],
    );
  }
}
