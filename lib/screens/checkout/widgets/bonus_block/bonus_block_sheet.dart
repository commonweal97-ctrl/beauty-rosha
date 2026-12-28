// lib/screens/checkout/widgets/bonus_block/bonus_block_sheet.dart
part of '../bonus_block.dart';

extension _BonusBlockSheet on _BonusBlockState {
  void _editBonus() {
    final controller = TextEditingController(text: _bonusToSpend.toString());
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.colors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Заголовок
                  Text(
                    'Списать бонусы',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Builder(
                    builder: (ctx) {
                      final cur = context.watch<CurrencyProvider>();
                      final isRub = cur.currency == 'RUB';
                      final rate = isRub
                          ? 1.0
                          : (1.0 / (cur.rate == 0 ? 1 : cur.rate));
                      final availableConv = _bonusAvailable * rate;
                      final maxConv = _maxBonusRub * rate;
                      final availableStr = availableConv.toStringAsFixed(2);
                      final maxStr = maxConv.toStringAsFixed(2);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isRub)
                            Text(
                              'Доступно: $_bonusAvailable бонусов',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: context.colors.textMuted,
                              ),
                            )
                          else
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        'Доступно: $_bonusAvailable бонусов '
                                        '(≈ $availableStr ',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: cur.symbol,
                                    style: TextStyle(
                                      fontFamily: cur.fontFamily,
                                      fontSize: cur.symbolFontSize,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ')',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 2),
                          if (isRub && _bonusRate != null)
                            Text(
                              '${_bonusRate!.displayLabel} · '
                              'не более $_maxBonusRub',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.textMuted,
                              ),
                            )
                          else if (_bonusRate != null)
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        '${_bonusRate!.displayLabel} · '
                                        'не более $maxStr ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: cur.symbol,
                                    style: TextStyle(
                                      fontFamily: cur.fontFamily,
                                      fontSize: cur.symbolFontSize,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  // Поле (Apple-style)
                  Container(
                    decoration: BoxDecoration(
                      color: context.colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textMuted,
                        ),
                        suffix: Builder(
                          builder: (ctx) {
                            final cur = context.watch<CurrencyProvider>();
                            return Text(
                              cur.symbol,
                              style: TextStyle(
                                fontFamily: cur.fontFamily,
                                fontSize: cur.symbolFontSize,
                                fontWeight: FontWeight.w600,
                                color: context.colors.textMuted,
                              ),
                            );
                          },
                        ),
                        filled: false,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Быстрые кнопки
                  Row(
                    children: [
                      _quickChip(ctx, controller, 'Все', _bonusAvailable),
                      const SizedBox(width: 8),
                      _quickChip(
                        ctx,
                        controller,
                        '50%',
                        (_bonusAvailable / 2).floor(),
                      ),
                      const SizedBox(width: 8),
                      _quickChip(ctx, controller, 'Макс', _maxBonusRub),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Списать
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        _onBonusChanged(controller.text);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.brand,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Списать',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Отмена
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      'Отмена',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _quickChip(
    BuildContext ctx,
    TextEditingController controller,
    String label,
    int amount,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.text = amount.toString(),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
