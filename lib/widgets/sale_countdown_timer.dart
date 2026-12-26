// lib/widgets/sale_countdown_timer.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Таймер обратного отсчёта до конца акции.
class SaleCountdownTimer extends StatefulWidget {
  /// Создаёт [SaleCountdownTimer].
  const SaleCountdownTimer({
    required this.saleEndDate,
    super.key,
    this.saleStartDate,
    this.compact = false,
    this.now,
  });

  /// Дата окончания акции.
  final DateTime saleEndDate;

  /// Дата начала (для проверки «акция ещё не началась»).
  final DateTime? saleStartDate;

  /// Компактный вид (маленький шрифт).
  final bool compact;

  /// Инъекция времени (тесты); по умолчанию DateTime.now.
  final DateTime Function()? now;

  @override
  State<SaleCountdownTimer> createState() => _SaleCountdownTimerState();
}

class _SaleCountdownTimerState extends State<SaleCountdownTimer> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  double _progress = 1;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateRemaining() {
    final now = widget.now?.call() ?? DateTime.now();
    final remaining = widget.saleEndDate.difference(now);

    if (remaining.isNegative || remaining == Duration.zero) {
      if (mounted) {
        setState(() {
          _remaining = Duration.zero;
          _progress = 0.0;
        });
      }
      _timer?.cancel();
      return;
    }

    // Единая логика для всех режимов
    final progress = _calculateProgress(now, remaining);

    if (mounted) {
      setState(() {
        _remaining = remaining;
        _progress = progress;
      });
    }
  }

  double _calculateProgress(DateTime now, Duration remaining) {
    // Если есть дата начала — считаем от неё
    if (widget.saleStartDate != null) {
      final totalDuration = widget.saleEndDate.difference(
        widget.saleStartDate!,
      );
      if (totalDuration.inSeconds > 0) {
        return (remaining.inSeconds / totalDuration.inSeconds).clamp(0.0, 1.0);
      }
    }

    // Дефолт: 7 дней (стандартная длительность акции)
    const defaultDuration = Duration(days: 7);
    return (remaining.inSeconds / defaultDuration.inSeconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) return const SizedBox.shrink();

    return widget.compact ? _buildCompact() : _buildFull();
  }

  Widget _buildCompact() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('🔥', style: TextStyle(fontSize: 10)),
        const SizedBox(width: 4),
        Text(
          _formatTime(_remaining),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildFull() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'До конца акции',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatTime(_remaining),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildProgressBar(),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final fillWidth = maxWidth * _progress;
        final indicatorPosition = (fillWidth - 8).clamp(0.0, maxWidth - 16.0);

        return SizedBox(
          height: 16,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              // Фоновая шкала
              Container(
                width: maxWidth,
                height: 6,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Заполненная часть
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: fillWidth.clamp(0.0, maxWidth),
                height: 6,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _getGradientColors()),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Огонёк-индикатор
              AnimatedPositioned(
                duration: const Duration(milliseconds: 500),
                left: indicatorPosition,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.colors.border,
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🔥', style: TextStyle(fontSize: 8)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Color> _getGradientColors() {
    if (_progress > 0.5) {
      return const [Color(0xFF4CAF50), Color(0xFF8BC34A)];
    } else if (_progress > 0.25) {
      return const [Color(0xFFFFA500), Color(0xFFFFC107)];
    } else {
      return const [Color(0xFFF44336), Color(0xFFFF5722)];
    }
  }

  String _formatTime(Duration d) {
    final days = d.inDays;
    final hours = d.inHours % 24;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;

    if (days > 0) {
      return '$days дн '
          '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
