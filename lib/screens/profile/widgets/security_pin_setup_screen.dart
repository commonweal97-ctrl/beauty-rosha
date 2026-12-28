import 'package:beauty_rosha/core/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// ===== ЭКРАН УСТАНОВКИ PIN =====

/// Экран установки PIN-кода.
class SecurityPinSetupScreen extends StatefulWidget {
  /// Создаёт экран установки PIN.
  const SecurityPinSetupScreen({required this.onPinSet, super.key});

  /// Колбэк после успешной установки PIN.
  final void Function(String pin) onPinSet;

  @override
  State<SecurityPinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<SecurityPinSetupScreen> {
  String _pin = '';
  String _firstPin = '';
  bool _isConfirm = false;
  String? _error;

  void _onKey(String key) {
    HapticFeedback.lightImpact();
    if (_pin.length >= 4) return;
    setState(() {
      _pin += key;
      _error = null;
    });
    if (_pin.length == 4) {
      Future<void>.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        if (!_isConfirm) {
          _firstPin = _pin;
          _pin = '';
          setState(() => _isConfirm = true);
        } else if (_pin == _firstPin) {
          widget.onPinSet(_firstPin);
          Navigator.pop(context);
        } else {
          _pin = '';
          setState(() => _error = 'PIN-коды не совпадают');
        }
      });
    }
  }

  void _onBackspace() {
    HapticFeedback.lightImpact();
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              _isConfirm ? 'Повторите PIN-код' : 'Придумайте PIN-код',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _isConfirm
                  ? 'Введите PIN-код ещё раз'
                  : '4 цифры для быстрого входа',
              style: TextStyle(
                fontSize: 15,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                4,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length
                        ? (_error != null ? Colors.red : context.colors.brand)
                        : context.colors.border,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  _buildRow(['1', '2', '3']),
                  const SizedBox(height: 16),
                  _buildRow(['4', '5', '6']),
                  const SizedBox(height: 16),
                  _buildRow(['7', '8', '9']),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const SizedBox(width: 72, height: 72),
                      _PinKey(label: '0', onTap: () => _onKey('0')),
                      _PinKey(
                        label: '⌫',
                        isBackspace: true,
                        onTap: _onBackspace,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys
          .map((k) => _PinKey(label: k, onTap: () => _onKey(k)))
          .toList(),
    );
  }
}

class _PinKey extends StatefulWidget {
  const _PinKey({
    required this.label,
    required this.onTap,
    this.isBackspace = false,
  });
  final String label;
  final bool isBackspace;
  final VoidCallback onTap;

  @override
  State<_PinKey> createState() => _PinKeyState();
}

class _PinKeyState extends State<_PinKey> with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: _pressed ? context.colors.brand : context.colors.surfaceAlt,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: widget.isBackspace
            ? Icon(
                Icons.backspace_outlined,
                size: 26,
                color: _pressed ? Colors.white : context.colors.textPrimary,
              )
            : Text(
                widget.label,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w500,
                  color: _pressed ? Colors.white : context.colors.textPrimary,
                ),
              ),
      ),
    );
  }
}
