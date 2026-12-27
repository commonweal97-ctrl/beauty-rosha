import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Bottom sheet изменения email (2 шага: email -> код).
Future<void> showEmailChangeSheet(
  BuildContext context, {
  required String currentEmail,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => EmailChangeSheet(currentEmail: currentEmail),
  );
}

/// Состояние шита изменения email.
class EmailChangeSheet extends StatefulWidget {
  /// Создаёт шит.
  const EmailChangeSheet({required this.currentEmail, super.key});

  /// Текущий email (из UserProvider).
  final String currentEmail;

  @override
  State<EmailChangeSheet> createState() => _EmailChangeSheetState();
}

class _EmailChangeSheetState extends State<EmailChangeSheet> {
  static const _logTag = 'EmailChangeSheet';

  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  String? _error;
  var _codeSent = false;
  var _isVerifying = false;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: context.colors.textMuted),
    filled: true,
    fillColor: context.colors.surfaceAlt,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.colors.brand, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );

  Future<void> _submit() async {
    final newEmail = _emailController.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(newEmail)) {
      setState(() => _error = 'Введите корректный email');
      return;
    }
    if (newEmail == widget.currentEmail) {
      setState(() => _error = 'Это ваш текущий email');
      return;
    }
    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      if (!_codeSent) {
        final result = await ApiService.post('/api/user/change-email', {
          'email': newEmail,
        });

        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'change-email (send code) failed: ${result.errorOrNull?.message}',
          );
          setState(() {
            _error =
                result.errorOrNull?.userMessage ?? 'Ошибка. Попробуйте позже';
            _isVerifying = false;
          });
          return;
        }

        setState(() {
          _codeSent = true;
          _isVerifying = false;
        });
      } else {
        final code = _codeController.text.trim();
        if (code.length != 6) {
          setState(() {
            _error = 'Введите 6-значный код';
            _isVerifying = false;
          });
          return;
        }
        final result = await ApiService.post('/api/user/change-email', {
          'email': newEmail,
          'code': code,
        });

        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'change-email (verify) failed: ${result.errorOrNull?.message}',
          );
          setState(() {
            _error = result.errorOrNull?.userMessage ?? 'Неверный код';
            _isVerifying = false;
          });
          return;
        }

        if (mounted) {
          context.read<UserProvider>().updateEmail(newEmail);
        }
        if (mounted) Navigator.pop(context);
      }
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'change-email unexpected error', e, st);
      setState(() {
        _error = 'Ошибка соединения';
        _isVerifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: 20),
          const Text(
            'Изменение email',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Текущий: ${widget.currentEmail}',
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
          const SizedBox(height: 24),
          if (!_codeSent) ...[
            Text(
              'Введите новый email',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: !_codeSent,
            style: const TextStyle(fontSize: 16),
            decoration: _inputDecoration('new@email.ru'),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 20),
            Text(
              'Введите код подтверждения',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              style: const TextStyle(fontSize: 16, letterSpacing: 4),
              textAlign: TextAlign.center,
              decoration: _inputDecoration('000000').copyWith(counterText: ''),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.colors.warningBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: context.colors.warningText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Код отправлен на указанный email',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.warningText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isVerifying ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.brand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _isVerifying
                    ? '...'
                    : _codeSent
                    ? 'Подтвердить'
                    : 'Отправить код',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
