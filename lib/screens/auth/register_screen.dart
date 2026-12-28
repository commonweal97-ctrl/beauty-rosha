// lib/screens/auth/register_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/auth/otp_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

part 'register/register_screen_view.dart';

/// Экран регистрации.
class RegisterScreen extends StatefulWidget {
  /// Создаёт экран.
  const RegisterScreen({
    required this.identifier,
    required this.type,
    super.key,
    this.prefillData,
  });

  /// Идентификатор (телефон/email).
  final String identifier;

  /// Тип (`phone`/`email`).
  final String type;

  /// Предзаполнение.
  final Map<String, String>? prefillData;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _logTag = 'RegisterScreen';

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  bool _termsAccepted = false;
  bool _subscribe = true;
  String? _error;
  String _countryCode = '7';
  String _countryDial = '+7';
  String _countryFlag = '🇷🇺';

  final List<Map<String, dynamic>> _countries = [
    {
      'code': 'ru',
      'dial_code': '7',
      'flag': '🇷🇺',
      'name': 'Россия',
      'max_digits': 10,
    },
    {
      'code': 'kz',
      'dial_code': '7',
      'flag': '🇰🇿',
      'name': 'Казахстан',
      'max_digits': 10,
    },
    {
      'code': 'by',
      'dial_code': '375',
      'flag': '🇧🇾',
      'name': 'Беларусь',
      'max_digits': 9,
    },
  ];

  int get _maxDigits {
    final country = _countries.firstWhere(
      (c) => c['dial_code'] == _countryCode,
      orElse: () => _countries.first,
    );
    return country['max_digits'] as int;
  }

  @override
  void initState() {
    super.initState();
    if (widget.prefillData != null) {
      _firstNameController.text = widget.prefillData!['first_name'] ?? '';
      _lastNameController.text = widget.prefillData!['last_name'] ?? '';

      if (widget.prefillData!['phone']?.isNotEmpty ?? false) {
        var phone = widget.prefillData!['phone']!.replaceAll(RegExp(r'\D'), '');
        if (phone.length > _maxDigits) phone = phone.substring(0, _maxDigits);
        _phoneController.text = phone;
        _onPhoneChanged(phone);
      }
    }

    if (widget.type == 'phone' && widget.prefillData == null) {
      var phone = widget.identifier.replaceAll(RegExp(r'\D'), '');

      if (phone.startsWith('375') || phone.startsWith('7375')) {
        if (phone.startsWith('7375')) phone = phone.substring(1);
        if (phone.startsWith('375')) phone = phone.substring(3);
        setState(() {
          _countryCode = '375';
          _countryDial = '+375';
          _countryFlag = '🇧🇾';
        });
      } else if (phone.startsWith('77') && phone.length > 10) {
        phone = phone.substring(1);
      } else if (phone.startsWith('7') && phone.length > 10) {
        phone = phone.substring(1);
      } else if (phone.startsWith('8')) {
        phone = '7${phone.substring(1)}';
      }

      _phoneController.text = phone;
      _onPhoneChanged(phone);
    } else if (widget.type == 'email') {
      _emailController.text = widget.identifier;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onPhoneChanged(String value) {
    var digits = value.replaceAll(RegExp(r'\D'), '');

    if ((digits.startsWith('375') || digits.startsWith('7375')) &&
        _countryCode != '375') {
      setState(() {
        _countryCode = '375';
        _countryDial = '+375';
        _countryFlag = '🇧🇾';
      });
      if (digits.startsWith('7375')) digits = digits.substring(1);
      if (digits.startsWith('375')) digits = digits.substring(3);
    } else if (_countryCode == '375') {
      if (digits.startsWith('7') || digits.startsWith('8')) {
        setState(() {
          _countryCode = '7';
          _countryDial = '+7';
        });
        if (digits.startsWith('8')) digits = '7${digits.substring(1)}';
        if (digits.startsWith('77') && digits.length > 10) {
          digits = digits.substring(1);
        }
        if (digits.startsWith('7')) digits = digits.substring(1);
      }
    } else {
      if (digits.startsWith('77') && digits.length > 10) {
        digits = digits.substring(1);
      }
      if (digits.startsWith('8')) {
        digits = '7${digits.substring(1)}';
      }

      if (digits.startsWith('7') && digits.length >= 2) {
        setState(() => _countryFlag = '🇰🇿');
      } else if (digits.startsWith('9') ||
          digits.startsWith('3') ||
          digits.startsWith('4') ||
          digits.startsWith('5') ||
          digits.startsWith('6') ||
          digits.startsWith('8')) {
        setState(() => _countryFlag = '🇷🇺');
      }
    }

    final maxDigits = _countryCode == '375' ? 9 : 10;
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);

    var formatted = '';
    if (_countryCode == '7') {
      if (digits.isNotEmpty) {
        formatted += digits.substring(0, digits.length > 3 ? 3 : digits.length);
      }
      if (digits.length > 3) {
        formatted +=
            ' ${digits.substring(3, digits.length > 6 ? 6 : digits.length)}';
      }
      if (digits.length > 6) {
        formatted +=
            ' ${digits.substring(6, digits.length > 8 ? 8 : digits.length)}';
      }
      if (digits.length > 8) formatted += ' ${digits.substring(8)}';
    } else if (_countryCode == '375') {
      if (digits.isNotEmpty) {
        formatted += digits.substring(0, digits.length > 2 ? 2 : digits.length);
      }
      if (digits.length > 2) {
        formatted +=
            ' ${digits.substring(2, digits.length > 5 ? 5 : digits.length)}';
      }
      if (digits.length > 5) {
        formatted +=
            ' ${digits.substring(5, digits.length > 7 ? 7 : digits.length)}';
      }
      if (digits.length > 7) formatted += ' ${digits.substring(7)}';
    } else {
      formatted = digits;
    }
    _phoneController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() => _error = null);
  }

  void _showCountryPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.surface,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Выберите страну',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              ..._countries.map(
                (c) => ListTile(
                  leading: Text(
                    c['flag'] as String,
                    style: const TextStyle(fontSize: 32),
                  ),
                  title: Text(
                    c['name'] as String,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Text(
                    '+${c['dial_code']}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    setState(() {
                      _countryCode = c['dial_code'] as String;
                      _countryDial = '+${c['dial_code']}';
                      _countryFlag = c['flag'] as String;
                      _phoneController.clear();
                    });
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _register() async {
    if (_firstNameController.text.trim().length < 2) {
      setState(() => _error = 'Введите имя (минимум 2 символа)');
      return;
    }
    if (_lastNameController.text.trim().length < 2) {
      setState(() => _error = 'Введите фамилию (минимум 2 символа)');
      return;
    }
    if (!_emailController.text.trim().contains('@')) {
      setState(() => _error = 'Введите корректный email');
      return;
    }
    if (_phoneController.text.replaceAll(RegExp(r'\D'), '').length <
        _maxDigits) {
      setState(() => _error = 'Введите номер телефона полностью');
      return;
    }
    if (!_termsAccepted) {
      setState(() => _error = 'Примите условия обработки данных');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      var digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
      String normalizedPhone;

      if (_countryCode == '7') {
        if (digits.startsWith('77') && digits.length > 10) {
          digits = digits.substring(1);
        }
        if (digits.startsWith('8')) {
          digits = '7${digits.substring(1)}';
        }
        normalizedPhone = '+7$digits';
      } else if (_countryCode == '375') {
        if (digits.startsWith('7375')) {
          digits = digits.substring(1);
        }
        normalizedPhone = '+375$digits';
      } else {
        normalizedPhone = '+$_countryCode$digits';
      }

      final email = _emailController.text.trim();

      // Проверка телефона
      final checkPhone = await ApiService.checkUserExists(
        normalizedPhone,
        'phone',
      );

      if (checkPhone.isFailure) {
        if (mounted) {
          setState(() {
            _error = checkPhone.errorOrNull?.userMessage ?? 'Ошибка соединения';
            _isLoading = false;
          });
        }
        return;
      }

      final phoneData = checkPhone.valueOrNull?['data'];
      if (phoneData is Map && phoneData['exists'] == true) {
        if (mounted) {
          setState(() {
            _error = 'Пользователь с таким телефоном уже существует';
            _isLoading = false;
          });
        }
        return;
      }

      // Проверка email
      if (email.isNotEmpty && email.contains('@')) {
        final checkEmail = await ApiService.checkUserExists(email, 'email');

        if (checkEmail.isFailure) {
          if (mounted) {
            setState(() {
              _error =
                  checkEmail.errorOrNull?.userMessage ?? 'Ошибка соединения';
              _isLoading = false;
            });
          }
          return;
        }

        final emailData = checkEmail.valueOrNull?['data'];
        if (emailData is Map && emailData['exists'] == true) {
          if (mounted) {
            setState(() {
              _error = 'Пользователь с таким email уже существует';
              _isLoading = false;
            });
          }
          return;
        }
      }

      // Регистрация
      final result = await ApiService.register(
        phone: normalizedPhone,
        email: email,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        subscribe: _subscribe,
        termsAccepted: _termsAccepted,
      );

      if (!mounted) return;

      if (result.isFailure) {
        setState(
          () =>
              _error = result.errorOrNull?.userMessage ?? 'Ошибка регистрации',
        );
        return;
      }

      final response = result.valueOrNull;
      if (response == null || response['data'] == null) {
        setState(() => _error = 'Ошибка регистрации');
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => OtpScreen(
            userId: 0,
            email: email,
            isRegistration: true,
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            phone: normalizedPhone,
          ),
        ),
      );
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'register failed', e, st);
      if (mounted) setState(() => _error = 'Ошибка соединения');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openTerms() async {
    final uri = Uri.parse('https://бьютироща.рф/terms');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _toggleTerms() => setState(() => _termsAccepted = !_termsAccepted);

  void _toggleSubscribe() => setState(() => _subscribe = !_subscribe);

  @override
  Widget build(BuildContext context) => _buildRegisterView(context);
}
