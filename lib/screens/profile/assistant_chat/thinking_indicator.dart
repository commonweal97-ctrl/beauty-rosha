// lib/screens/profile/assistant_chat/thinking_indicator.dart
// Индикатор «Аля думает» — цикл фраз (SSOT — UI-статус, не данные).
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Индикатор «думает» с циклом фраз.
class ThinkingIndicator extends StatefulWidget {
  /// Создаёт [ThinkingIndicator].
  const ThinkingIndicator({this.thinking, this.intervalMs = 4000, super.key});

  /// Фразы (с сервера; null/пусто — дефолт).
  final List<String>? thinking;

  /// Интервал смены фраз (мс).
  final int intervalMs;

  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator> {
  static const _defaultPhrases = [
    'Размышляет…',
    'Анализирует вопрос…',
    'Подбирает товары…',
    'Думает…',
  ];

  List<String> get _phrases =>
      (widget.thinking != null && widget.thinking!.isNotEmpty)
      ? widget.thinking!
      : _defaultPhrases;

  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      Duration(milliseconds: widget.intervalMs < 500 ? 500 : widget.intervalMs),
      (_) {
        if (!mounted) return;
        setState(() => _idx = (_idx + 1) % _phrases.length);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.colors.brand,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _phrases[_idx],
            style: TextStyle(color: context.colors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
