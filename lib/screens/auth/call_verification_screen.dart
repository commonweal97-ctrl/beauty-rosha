// lib/screens/auth/call_verification_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/auth_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

part 'call_verification/call_verification_view.dart';

/// Экран подтверждения телефона звонком (без OTP).
class CallVerificationScreen extends StatefulWidget {
  /// Создаёт [CallVerificationScreen].
  const CallVerificationScreen({
    required this.phone,
    required this.userId,
    super.key,
    this.email = '',
    this.isRegistration = false,
    this.firstName = '',
    this.lastName = '',
  });

  /// Номер телефона (для звонка).
  final String phone;

  /// ID пользователя.
  final int userId;

  /// Email (для регистрации).
  final String email;

  /// true = регистрация (новый юзер), false = смена номера.
  final bool isRegistration;

  /// Имя.
  final String firstName;

  /// Фамилия.
  final String lastName;

  @override
  State<CallVerificationScreen> createState() => _CallVerificationScreenState();
}

class _CallVerificationScreenState extends State<CallVerificationScreen> {
  static const _logTag = 'CallVerificationScreen';

  Timer? _checkTimer;
  Timer? _countdownTimer;
  Timer? _verifyCountdownTimer;
  bool _isWaiting = false;
  bool _isChecking = false;
  bool _isVerifying = false;
  String? _error;
  int _secondsLeft = 300;
  int _verifySecondsLeft = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startChecking();
      _startCountdown();
    });
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _countdownTimer?.cancel();
    _verifyCountdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsLeft = 300;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          timer.cancel();
          _isWaiting = false;
        }
      });
    });
  }

  void _startChecking() {
    setState(() {
      _isWaiting = true;
      _error = null;
    });

    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      await _checkVerification();
    });
  }

  String get _timerText {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _verifyTimerText {
    final s = _verifySecondsLeft.toString().padLeft(2, '0');
    return '00:$s';
  }

  Future<void> _checkVerification() async {
    if (_isChecking) return;
    _isChecking = true;

    try {
      final result = await ApiService.checkCallVerification(widget.phone);

      if (!mounted) return;

      if (result.isSuccess && result.valueOrNull?['verified'] == true) {
        _checkTimer?.cancel();
        _countdownTimer?.cancel();
        _verifyCountdownTimer?.cancel();

        await _performLogin();
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'checkVerification failed', e);
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _performLogin() async {
    try {
      if (widget.isRegistration) {
        await _registerByCall();
        return;
      }

      final userResult = await ApiService.checkUser(widget.phone, 'phone');

      if (userResult.isFailure) {
        if (mounted) {
          setState(() {
            _error = userResult.errorOrNull?.userMessage ?? 'Ошибка входа';
            _isVerifying = false;
          });
        }
        return;
      }

      final userData = userResult.valueOrNull?['data'];
      if (userData is! Map || userData['exists'] != true) {
        if (mounted) {
          setState(() {
            _error = 'Пользователь не найден';
            _isVerifying = false;
          });
        }
        return;
      }

      final userId = userData['user_id'];
      final userName = userData['user_name'] ?? '';
      final userEmail = userData['user_email'] ?? widget.email;

      final loginResult = await ApiService.post('/api/auth/login-by-call', {
        'phone': widget.phone,
      });

      final token = loginResult.isSuccess
          ? ((loginResult.valueOrNull?['remember_token'] as String?) ?? '')
          : '';

      if (token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('remember_token', token);
        await ApiService.setCookie('remember_token=$token');
      }

      await AuthService.saveLogin(
        userId: asInt(userId) ?? 0,
        name: asString(userName) ?? '',
        email: asString(userEmail),
      );

      if (!mounted) return;

      context.read<AuthProvider>().setLoggedIn(
        isLoggedIn: true,
        userId: asInt(userId) ?? 0,
        name: asString(userName) ?? '',
        email: asString(userEmail),
        token: token,
      );

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loginByCall failed', e, st);
      if (mounted) {
        setState(() {
          _error = 'Ошибка входа';
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _registerByCall() async {
    try {
      final registerResult =
          await ApiService.post('/api/auth/register-by-call', {
            'phone': widget.phone,
            'email': widget.email,
            'first_name': widget.firstName,
            'last_name': widget.lastName,
          });

      if (registerResult.isFailure) {
        if (mounted) {
          setState(() {
            _error =
                registerResult.errorOrNull?.userMessage ?? 'Ошибка регистрации';
            _isVerifying = false;
          });
        }
        return;
      }

      final response = registerResult.valueOrNull ?? const {};
      final data = asMap(response['data']);
      if (data == null) {
        if (mounted) {
          setState(() {
            _error = 'Ошибка регистрации';
            _isVerifying = false;
          });
        }
        return;
      }

      final userId = asInt(data['user_id']) ?? 0;
      final token = asString(response['remember_token']) ?? '';
      final userData = asMap(data['user']);
      final name =
          asString(userData?['name']) ??
          '${widget.firstName} ${widget.lastName}';
      final email = asString(userData?['email']) ?? widget.email;

      if (token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('remember_token', token);
        await ApiService.setCookie('remember_token=$token');
      }

      await AuthService.saveLogin(userId: userId, name: name, email: email);

      if (!mounted || userId <= 0) return;

      context.read<AuthProvider>().setLoggedIn(
        isLoggedIn: true,
        userId: userId,
        name: name,
        email: email,
        token: token,
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'registerByCall failed', e, st);
      if (mounted) {
        setState(() {
          _error = 'Ошибка соединения';
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _callNumber() async {
    setState(() {
      _isVerifying = true;
      _isWaiting = false;
      _verifySecondsLeft = 30;
    });

    _verifyCountdownTimer?.cancel();
    _verifyCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_verifySecondsLeft > 0) {
          _verifySecondsLeft--;
        } else {
          timer.cancel();
          _isVerifying = false;
        }
      });
    });

    unawaited(
      ApiService.callVerification(widget.phone).then((result) {
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'callVerification failed: ${result.errorOrNull?.message}',
          );
        }
      }),
    );

    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      await _checkVerification();
    });

    final uri = Uri.parse('tel:+79803043674');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) => _buildCallVerificationView(context);
}
