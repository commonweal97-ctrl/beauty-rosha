import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/common/phone_input.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bottom sheet изменения телефона (2 шага: номер -> call-verification).
Future<void> showPhoneChangeSheet(
  BuildContext context, {
  required String currentPhone,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => PhoneChangeSheet(currentPhone: currentPhone),
  );
}

/// Состояние шита изменения телефона.
class PhoneChangeSheet extends StatefulWidget {
  /// Создаёт шит.
  const PhoneChangeSheet({required this.currentPhone, super.key});

  /// Текущий телефон (из UserProvider).
  final String currentPhone;

  @override
  State<PhoneChangeSheet> createState() => _PhoneChangeSheetState();
}

class _PhoneChangeSheetState extends State<PhoneChangeSheet> {
  static const _logTag = 'PhoneChangeSheet';
  static final _nonPhone = RegExp('[^0-9+]');

  final _phoneController = TextEditingController();
  final _phoneKey = GlobalKey<PhoneInputState>();
  String? _error;
  var _step = 1;
  var _phoneForVerify = '';
  var _isVerifying = false;
  var _verified = false;
  var _callTo = '+7 (980) 304-36-74';
  Timer? _pollTimer;

  @override
  void dispose() {
    _pollTimer?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  String _fullPhone() {
    if (_phoneForVerify.isNotEmpty) return _phoneForVerify;
    final state = _phoneKey.currentState;
    if (state != null && state.digitsOnly.isNotEmpty) {
      return state.digitsOnly;
    }
    return _phoneController.text.replaceAll(RegExp('[^0-9]'), '');
  }

  Future<bool> _verifyAndConfirm() async {
    try {
      final phone = _fullPhone();
      final r = await ApiService.get(
        '/api/auth/check-call-verification?phone=${Uri.encodeComponent(phone)}',
        forceRefresh: true,
      );
      if (!(r.isSuccess && r.valueOrNull?['verified'] == true)) {
        return false;
      }
      final confirm = await ApiService.post(
        '/api/user/change-phone/confirm',
        {},
      );
      if (!mounted) return false;
      if (confirm.isSuccess) {
        final newPhone =
            (asMap(asMap(confirm.valueOrNull)?['data'])?['phone'] ?? '')
                .toString();
        if (mounted && newPhone.isNotEmpty) {
          context.read<UserProvider>().updatePhone(newPhone);
        }
        setState(() => _verified = true);
        await Future<void>.delayed(const Duration(milliseconds: 1600));
        if (mounted) Navigator.pop(context);
        return true;
      } else {
        setState(() {
          _error =
              confirm.errorOrNull?.userMessage ?? 'Не удалось сменить номер';
        });
        return false;
      }
    } on Exception catch (_) {
      return false;
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (t) async {
      if (!mounted) {
        t.cancel();
        return;
      }
      final ok = await _verifyAndConfirm();
      if (ok) t.cancel();
    });
  }

  Future<void> _openDial() async {
    final telClean = _callTo.replaceAll(_nonPhone, '');
    final url = Uri.parse('tel:$telClean');
    try {
      await launchUrl(url);
    } on Exception catch (_) {}
  }

  Future<void> _onPrimaryPressed() async {
    if (_step == 1) {
      final inputState = _phoneKey.currentState;
      if (inputState == null || !inputState.isValid) {
        setState(() => _error = 'Введите номер полностью');
        return;
      }
      setState(() {
        _isVerifying = true;
        _error = null;
      });
      try {
        final result = await ApiService.post('/api/user/change-phone/request', {
          'phone': inputState.digitsOnly,
        });
        if (!mounted) return;
        if (result.isFailure) {
          setState(() {
            _error =
                result.errorOrNull?.userMessage ?? 'Ошибка. Попробуйте позже';
            _isVerifying = false;
          });
          return;
        }
        final data = result.valueOrNull?['data'];
        if (data is Map && data['call_to'] != null) {
          _callTo = data['call_to'].toString();
        }
        // Сохраняем номер ДО скрытия PhoneInput
        _phoneForVerify = inputState.digitsOnly;
        setState(() {
          _step = 2;
          _isVerifying = false;
        });
        _startPolling();
      } on Exception catch (e, st) {
        AppLogger.error(_logTag, 'change-phone error', e, st);
        setState(() {
          _error = 'Ошибка соединения';
          _isVerifying = false;
        });
      }
    } else {
      await _openDial();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 24,
        right: 24,
        top: 16,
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
          const SizedBox(height: 24),
          Text(
            _verified
                ? 'Телефон изменён'
                : _step == 1
                ? 'Изменение телефона'
                : 'Подтвердите номер',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _verified
                ? 'Новый номер привязан к вашему аккаунту'
                : _step == 1
                ? (widget.currentPhone.isNotEmpty
                      ? 'Текущий: ${widget.currentPhone}'
                      : 'Введите новый номер телефона')
                : 'Ожидаем звонок с нового номера',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: context.colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (_step == 1 && !_verified)
            PhoneInput(
              key: _phoneKey,
              controller: _phoneController,
              hasError: _error != null,
              onPhoneChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          if (_step == 2 && !_verified) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.colors.brand.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.colors.brand.withValues(alpha: 0.20),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Позвоните на номер',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _openDial,
                    child: Text(
                      _callTo,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.colors.brand,
                        letterSpacing: -0.3,
                        decoration: TextDecoration.underline,
                        decorationColor: context.colors.brand,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Звонок должен быть с нового номера.\n'
                    'Соединение автоматически подтвердится.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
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
                    'Ожидание звонка…',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (_verified)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.colors.success.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: context.colors.success,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Готово!',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          if (!_verified)
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isVerifying ? null : _onPrimaryPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.brand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _isVerifying
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _step == 1 ? 'Продолжить' : 'Позвонить',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
