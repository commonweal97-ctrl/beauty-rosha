import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

/// Rive-маскот (кот) с анимацией.
class CatWidget extends StatefulWidget {
  /// Создаёт [CatWidget].
  const CatWidget({super.key, this.size = 200, this.onTap});

  /// Rive (нативная FFI) не работает в unit-тестах — тесты ставят false.
  static bool riveEnabled = true;

  /// Размер виджета.
  final double size;

  /// Обработчик тапа.
  final VoidCallback? onTap;

  @override
  State<CatWidget> createState() => _CatWidgetState();
}

class _CatWidgetState extends State<CatWidget> {
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstanceTrigger? _tapTrigger;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _initRive();
  }

  Future<void> _initRive() async {
    if (!CatWidget.riveEnabled) return;
    try {
      final file = await rive.File.asset(
        'assets/rive/cat.riv',
        riveFactory: rive.Factory.rive,
      );
      if (file == null) {
        if (mounted) setState(() => _error = 'file null');
        return;
      }
      final controller = rive.RiveWidgetController(file);
      final vmi = controller.dataBind(const rive.AutoBind());
      if (mounted) {
        setState(() {
          _controller = controller;
          _tapTrigger = vmi.trigger('tap');
        });
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = 'err: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ДИАГНОСТИКА: если ошибка — показываем красный текст
    if (_error.isNotEmpty) {
      return Container(
        width: widget.size,
        height: widget.size,
        color: Colors.yellow,
        child: Center(
          child: Text(
            _error,
            style: const TextStyle(fontSize: 10, color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_controller == null) {
      // ДИАГНОСТИКА: если контроллер ещё не готов — показываем серый квадрат
      return Container(
        width: widget.size,
        height: widget.size,
        color: Colors.grey.withValues(alpha: 0.3),
        child: const Center(
          child: Text('loading', style: TextStyle(fontSize: 10)),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        _tapTrigger?.trigger();
        widget.onTap?.call();
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: rive.RiveWidget(controller: _controller!),
      ),
    );
  }
}
