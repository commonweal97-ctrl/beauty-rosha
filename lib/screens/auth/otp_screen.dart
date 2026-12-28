import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/call_verification_screen.dart';
import 'package:beauty_rosha/screens/auth/register_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/auth_service.dart';
import 'package:flutter/services.dart';
// lib/screens/auth/otp_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'otp/otp_screen_view.dart';

/// Экран ввода OTP.
class OtpScreen extends StatefulWidget {
  /// Создаёт экран.
  const OtpScreen({
    required this.userId,
    super.key,
    this.email = '',
    this.isRegistration = false,
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
  });

  /// ID пользователя.
  final int userId;

  /// Email.
  final String email;

  /// Регистрация.
  final bool isRegistration;

  /// Имя.
  final String firstName;

  /// Фамилия.
  final String lastName;

  /// Телефон.
  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const _logTag = 'OtpScreen';

  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  String? _error;
  int _attempts = 0;
  int _secondsLeft = 60;
  bool _canResend = false;

  String _maskedEmail(String email) {
    if (!email.contains('@')) return '';
    final parts = email.split('@');
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 2) return '${name[0]}***@$domain';
    return '${name.substring(0, 2)}***@$domain';
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
          _startTimer();
        } else {
          _canResend = true;
        }
      });
    });
  }

  Future<void> _resendOtp() async {
    setState(() {
      _canResend = false;
      _secondsLeft = 60;
      _error = null;
      for (final c in _controllers) {
        c.clear();
      }
    });

    if (widget.isRegistration) {
      if (mounted) {
        setState(() => _error = 'Код уже отправлен. Проверьте почту.');
      }
      _startTimer();
      return;
    }

    final result = await ApiService.sendOtp(widget.userId);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'resendOtp failed: ${result.errorOrNull?.message}',
      );
      if (mounted) setState(() => _error = 'Ошибка отправки');
      return;
    }

    _startTimer();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    setState(() => _error = null);
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    final code = _code;
    if (code.length != 6) return;

    setState(() => _isLoading = true);

    try {
      final result = await ApiService.verifyOtp(widget.userId, code);
      if (!mounted) return;

      if (result.isFailure) {
        _attempts++;
        setState(() {
          _error = _attempts >= 3
              ? 'Слишком много попыток.'
              : 'Неверный код. Осталось ${3 - _attempts} попытки';
          for (final c in _controllers) {
            c.clear();
          }
        });
        _focusNodes[0].requestFocus();
        return;
      }

      final response = result.valueOrNull ?? const {};
      final data = asMap(response['data']);

      final newUserId = asInt(data?['user_id']) ?? widget.userId;
      final token = asString(response['remember_token']) ?? '';

      if (token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('remember_token', token);
        await ApiService.setCookie('remember_token=$token');
        await AuthService.saveRememberToken(token);
      }

      final userData = asMap(data?['user']);
      final userName = asString(userData?['name']) ?? '';
      final userEmail = asString(userData?['email']) ?? widget.email;
      final userPhone = asString(userData?['phone']) ?? '';

      await AuthService.saveLogin(
        userId: newUserId,
        name: userName,
        email: userEmail,
      );

      if (!mounted) return;

      context.read<AuthProvider>().setLoggedIn(
        isLoggedIn: true,
        userId: newUserId,
        name: userName,
        phone: userPhone,
        email: userEmail,
        token: token,
      );

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'verify failed', e, st);
      if (mounted) setState(() => _error = 'Ошибка соединения');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String get _timerText {
    final m = _secondsLeft ~/ 60;
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) => _buildOtpView(context);
}
