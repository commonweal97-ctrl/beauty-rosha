// lib/screens/profile/settings_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/theme_provider.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/profile/notification_settings_screen.dart';
import 'package:beauty_rosha/screens/profile/security_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/common/index.dart';
import 'package:beauty_rosha/widgets/common/phone_input.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Настройки профиля.
class SettingsScreen extends StatefulWidget {
  /// Создаёт экран.
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _logTag = 'SettingsScreen';
  static final _nonPhone = RegExp('[^0-9+]');

  bool _vibrationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProvider>().loadUserData();
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
    });
  }

  Future<void> _setCurrency(String currency) async {
    await context.read<CurrencyProvider>().setCurrency(currency);
    if (!mounted) return;
    // SSOT: bonus_rate перезагрузить под новую валюту (1 бонус = 0.04 BYN).
    unawaited(context.read<BonusProvider>().loadBalance(forceRefresh: true));
    unawaited(context.read<CatalogProvider>().refreshProducts());
    unawaited(context.read<CartProvider>().loadFullCart());
    unawaited(context.read<HomeRecommendationProvider>().refresh());
  }

  Future<void> _toggleVibration(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('vibration_enabled', value);
    if (!mounted) return;
    setState(() => _vibrationEnabled = value);
  }

  String _currencySymbol(String code) {
    switch (code) {
      case 'RUB':
        return '₽';
      case 'BYN':
        return '\u{E901}';
      case 'KZT':
        return '₸';
      default:
        return code;
    }
  }

  bool _isCustomFont(String code) => code == 'BYN';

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

  void _showEmailDialog() {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    String? error;
    var codeSent = false;
    var isVerifying = false;
    final currentEmail = context.read<UserProvider>().email;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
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
                'Текущий: $currentEmail',
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              if (!codeSent) ...[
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
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: !codeSent,
                style: const TextStyle(fontSize: 16),
                decoration: _inputDecoration('new@email.ru'),
              ),
              if (codeSent) ...[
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
                  controller: codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: const TextStyle(fontSize: 16, letterSpacing: 4),
                  textAlign: TextAlign.center,
                  decoration: _inputDecoration(
                    '000000',
                  ).copyWith(counterText: ''),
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
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: isVerifying
                      ? null
                      : () async {
                          final newEmail = emailController.text.trim();
                          if (!RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(newEmail)) {
                            setSheetState(
                              () => error = 'Введите корректный email',
                            );
                            return;
                          }
                          if (newEmail == currentEmail) {
                            setSheetState(
                              () => error = 'Это ваш текущий email',
                            );
                            return;
                          }
                          setSheetState(() {
                            isVerifying = true;
                            error = null;
                          });

                          try {
                            if (!codeSent) {
                              final result = await ApiService.post(
                                '/api/user/change-email',
                                {'email': newEmail},
                              );

                              if (result.isFailure) {
                                AppLogger.warning(
                                  _logTag,
                                  'change-email (send code) failed: '
                                  '${result.errorOrNull?.message}',
                                );
                                setSheetState(() {
                                  error =
                                      result.errorOrNull?.userMessage ??
                                      'Ошибка. Попробуйте позже';
                                  isVerifying = false;
                                });
                                return;
                              }

                              setSheetState(() {
                                codeSent = true;
                                isVerifying = false;
                              });
                            } else {
                              final code = codeController.text.trim();
                              if (code.length != 6) {
                                setSheetState(() {
                                  error = 'Введите 6-значный код';
                                  isVerifying = false;
                                });
                                return;
                              }
                              final result = await ApiService.post(
                                '/api/user/change-email',
                                {'email': newEmail, 'code': code},
                              );

                              if (result.isFailure) {
                                AppLogger.warning(
                                  _logTag,
                                  'change-email (verify) failed: '
                                  '${result.errorOrNull?.message}',
                                );
                                setSheetState(() {
                                  error =
                                      result.errorOrNull?.userMessage ??
                                      'Неверный код';
                                  isVerifying = false;
                                });
                                return;
                              }

                              if (mounted) {
                                context.read<UserProvider>().updateEmail(
                                  newEmail,
                                );
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          } on Exception catch (e, st) {
                            AppLogger.error(
                              _logTag,
                              'change-email unexpected error',
                              e,
                              st,
                            );
                            setSheetState(() {
                              error = 'Ошибка соединения';
                              isVerifying = false;
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    isVerifying
                        ? '...'
                        : codeSent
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
        ),
      ),
    );
  }

  Future<void> _showNameDialog() async {
    final auth = context.read<AuthProvider>();
    final parts = (auth.user.name ?? '').trim().split(RegExp(r'\s+'));
    final firstNameController = TextEditingController(
      text: parts.isNotEmpty ? parts.first : '',
    );
    final lastNameController = TextEditingController(
      text: parts.length > 1 ? parts.sublist(1).join(' ') : '',
    );
    String? error;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> save() async {
            final firstName = firstNameController.text.trim();
            final lastName = lastNameController.text.trim();
            final name = [
              firstName,
              lastName,
            ].where((p) => p.isNotEmpty).join(' ');
            if (name.length < 2) {
              setSheetState(() => error = 'Имя слишком короткое');
              return;
            }
            setSheetState(() {
              saving = true;
              error = null;
            });
            final r = await ApiService.post('/api/user/update-name', {
              'name': name,
            });
            if (!ctx.mounted) return;
            if (r.isSuccess && (r.valueOrNull?['success'] == true)) {
              auth.updateName(name);
              Navigator.pop(ctx);
            } else {
              setSheetState(() {
                saving = false;
                error =
                    asString(r.valueOrNull?['message']) ?? 'Ошибка сохранения';
              });
            }
          }

          return AnimatedPadding(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(
                ctx,
              ).viewInsets.bottom.clamp(0.0, double.infinity),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.colors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
                      child: Row(
                        children: [
                          Text(
                            'Имя и фамилия',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: TextField(
                        controller: firstNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Имя',
                          hintText: 'Александр',
                          errorText: error,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                      child: TextField(
                        controller: lastNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Фамилия',
                          hintText: 'Рощин',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Отмена'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: saving ? null : save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.colors.brand,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Сохранить',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showPhoneDialog() {
    final phoneController = TextEditingController();
    final phoneKey = GlobalKey<PhoneInputState>();
    String? error;
    var step = 1;
    var phoneForVerify = ''; // сохраняем fullPhone при переходе на шаг 2
    var isVerifying = false;
    var verified = false;
    var callTo = '+7 (980) 304-36-74';
    Timer? pollTimer;
    final currentPhone = context.read<UserProvider>().phone;

    String fullPhone() {
      if (phoneForVerify.isNotEmpty) return phoneForVerify;
      final state = phoneKey.currentState;
      if (state != null && state.digitsOnly.isNotEmpty) {
        return state.digitsOnly;
      }
      return phoneController.text.replaceAll(RegExp('[^0-9]'), '');
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      useRootNavigator: true,
      isDismissible: step == 1,
      enableDrag: step == 1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<bool> verifyAndConfirm() async {
            try {
              final phone = fullPhone();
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
              if (!ctx.mounted) return false;
              if (confirm.isSuccess) {
                final newPhone =
                    (asMap(asMap(confirm.valueOrNull)?['data'])?['phone'] ?? '')
                        .toString();
                if (mounted && newPhone.isNotEmpty) {
                  context.read<UserProvider>().updatePhone(newPhone);
                }
                setSheetState(() => verified = true);
                await Future<void>.delayed(const Duration(milliseconds: 1600));
                if (ctx.mounted) Navigator.pop(ctx);
                return true;
              } else {
                setSheetState(() {
                  error =
                      confirm.errorOrNull?.userMessage ??
                      'Не удалось сменить номер';
                });
                return false;
              }
            } on Exception catch (_) {
              return false;
            }
          }

          void startPolling() {
            pollTimer?.cancel();
            pollTimer = Timer.periodic(const Duration(seconds: 3), (t) async {
              if (!ctx.mounted) {
                t.cancel();
                return;
              }
              final ok = await verifyAndConfirm();
              if (ok) t.cancel();
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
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
                  verified
                      ? 'Телефон изменён'
                      : step == 1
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
                  verified
                      ? 'Новый номер привязан к вашему аккаунту'
                      : step == 1
                      ? (currentPhone.isNotEmpty
                            ? 'Текущий: $currentPhone'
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
                if (step == 1 && !verified)
                  PhoneInput(
                    key: phoneKey,
                    controller: phoneController,
                    hasError: error != null,
                    onPhoneChanged: (_) {
                      if (error != null) setSheetState(() => error = null);
                    },
                  ),
                if (step == 2 && !verified) ...[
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
                          onTap: () async {
                            final telClean = callTo.replaceAll(_nonPhone, '');
                            final url = Uri.parse('tel:$telClean');
                            try {
                              await launchUrl(url);
                            } on Exception catch (_) {}
                          },
                          child: Text(
                            callTo,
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
                if (verified)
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
                if (error != null)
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
                              error!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                if (!verified)
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: isVerifying
                          ? null
                          : () async {
                              if (step == 1) {
                                final inputState = phoneKey.currentState;
                                if (inputState == null || !inputState.isValid) {
                                  setSheetState(
                                    () => error = 'Введите номер полностью',
                                  );
                                  return;
                                }
                                setSheetState(() {
                                  isVerifying = true;
                                  error = null;
                                });
                                try {
                                  final result = await ApiService.post(
                                    '/api/user/change-phone/request',
                                    {'phone': inputState.digitsOnly},
                                  );
                                  if (!ctx.mounted) return;
                                  if (result.isFailure) {
                                    setSheetState(() {
                                      error =
                                          result.errorOrNull?.userMessage ??
                                          'Ошибка. Попробуйте позже';
                                      isVerifying = false;
                                    });
                                    return;
                                  }
                                  final data = result.valueOrNull?['data'];
                                  if (data is Map && data['call_to'] != null) {
                                    callTo = data['call_to'].toString();
                                  }
                                  // Сохраняем номер ДО скрытия PhoneInput
                                  phoneForVerify = inputState.digitsOnly;
                                  setSheetState(() {
                                    step = 2;
                                    isVerifying = false;
                                  });
                                  startPolling();
                                } on Exception catch (e, st) {
                                  AppLogger.error(
                                    _logTag,
                                    'change-phone error',
                                    e,
                                    st,
                                  );
                                  setSheetState(() {
                                    error = 'Ошибка соединения';
                                    isVerifying = false;
                                  });
                                }
                              } else {
                                // Открываем звонок — polling сам подхватит
                                final telClean = callTo.replaceAll(
                                  _nonPhone,
                                  '',
                                );
                                final url = Uri.parse('tel:$telClean');
                                try {
                                  await launchUrl(url);
                                } on Exception catch (_) {}
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.brand,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: isVerifying
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              step == 1 ? 'Продолжить' : 'Позвонить',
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
        },
      ),
    ).whenComplete(() {
      pollTimer?.cancel();
    });
  }

  Future<void> _clearCache() async {
    if (!mounted) return;

    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    final authProvider = context.read<AuthProvider>();

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Center(
          child: CircularProgressIndicator(color: context.colors.brand),
        ),
      ),
    );

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('cached_orders_data');
      await prefs.remove('cached_orders_timestamp');
      await prefs.remove('cached_cart_count');
      await prefs.remove('cached_qr_card');

      if (!authProvider.isLoggedIn) {
        await prefs.remove('guest_cart_items');
      }

      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Кэш успешно очищен'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: context.colors.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'clearCache failed', e, st);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Не удалось очистить кэш'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showClearCacheDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Очистка кэша',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Будут удалены сохранённые данные заказов, корзины и изображений. '
          'Это может ускорить работу приложения.',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Отмена',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _clearCache();
            },
            child: Text(
              'Очистить',
              style: TextStyle(
                color: context.colors.brand,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final authProvider = context.watch<AuthProvider>();
    final authUser = authProvider.user;
    final currencyProvider = context.watch<CurrencyProvider>();
    final initials = (authUser.name ?? 'К').substring(0, 1).toUpperCase();

    // Fallback: если UserProvider пусто — берём из AuthProvider
    final displayPhone = userProvider.phone.isNotEmpty
        ? userProvider.phone
        : (authUser.phone ?? '');
    final displayEmail = userProvider.email.isNotEmpty
        ? userProvider.email
        : (authUser.email ?? '');
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: 24,
                      bottom: bottomPadding + 32,
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.large(
                            child: Column(
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: context.colors.brandLight,
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  child: Center(
                                    child: Text(
                                      initials,
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w700,
                                        color: context.colors.brand,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: _showNameDialog,
                                  behavior: HitTestBehavior.opaque,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          authUser.name ?? 'Пользователь',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: context.colors.textPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: context.colors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GestureDetector(
                                  onTap: _showPhoneDialog,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.phone_android_outlined,
                                          size: 20,
                                          color: context.colors.textMuted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                displayPhone.isNotEmpty
                                                    ? displayPhone
                                                    : 'Не указан',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: context
                                                      .colors
                                                      .textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Нажмите для смены',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      context.colors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: _showEmailDialog,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.email_outlined,
                                          size: 20,
                                          color: context.colors.textMuted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            displayEmail.isNotEmpty
                                                ? displayEmail
                                                : 'Не указан',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: context.colors.textPrimary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                          color: context.colors.textDisabled,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _showClearCacheDialog,
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                                size: 20,
                              ),
                              label: const Text(
                                'Очистить кэш',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: context.colors.brand,
                                side: BorderSide(
                                  color: context.colors.brand,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                backgroundColor: context.colors.surface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Уведомления',
                              subtitle: 'Выберите, какие хотите получать',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const NotificationSettingsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: Column(
                              children: [
                                AppListTile(
                                  title: 'Валюта',
                                  subtitle: 'Выберите валюту',
                                  trailing: Text(
                                    _currencySymbol(currencyProvider.currency),
                                    style: TextStyle(
                                      fontSize:
                                          _isCustomFont(
                                            currencyProvider.currency,
                                          )
                                          ? 22
                                          : 16,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.brand,
                                      fontFamily:
                                          _isCustomFont(
                                            currencyProvider.currency,
                                          )
                                          ? 'NBRB'
                                          : null,
                                    ),
                                  ),
                                  onTap: _showCurrencyPicker,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Тема оформления',
                              subtitle: 'Системная, светлая или тёмная',
                              trailing: SegmentedButton<ThemeMode>(
                                segments: const [
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    icon: Icon(Icons.brightness_auto, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    icon: Icon(Icons.light_mode, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    icon: Icon(Icons.dark_mode, size: 16),
                                  ),
                                ],
                                selected: {context.watch<ThemeProvider>().mode},
                                onSelectionChanged: (modes) {
                                  context.read<ThemeProvider>().setMode(
                                    modes.first,
                                  );
                                },
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Безопасность',
                              subtitle: 'Управление входом, пин-код, пароль',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SecurityScreen(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: Column(
                              children: [
                                AppListTile(
                                  title: 'Вибрация',
                                  subtitle:
                                      'Телефон будет реагировать вибрацией '
                                      'на важные события',
                                  trailing: Switch(
                                    value: _vibrationEnabled,
                                    onChanged: _toggleVibration,
                                    activeThumbColor: context.colors.brand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () async {
                                await context.read<AuthProvider>().logout();
                                if (context.mounted) {
                                  Navigator.of(context).pushAndRemoveUntil(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                    (route) => false,
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.colors.brand,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Выйти из профиля',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: TextButton(
                              onPressed: _showDeleteConfirmation,
                              style: TextButton.styleFrom(
                                foregroundColor: context.colors.textMuted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Удалить профиль',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: Container(
                padding: EdgeInsets.only(top: topPadding, bottom: 4),
                color: context.colors.surface,
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: context.colors.brand,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Настройки',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCurrencyPicker() {
    final currencyProvider = context.read<CurrencyProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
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
            const SizedBox(height: 20),
            const Text(
              'Выберите валюту',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            _CurrencyOption(
              currency: 'RUB',
              symbol: '₽',
              label: 'Российский рубль',
              isSelected: currencyProvider.currency == 'RUB',
              onTap: () {
                _setCurrency('RUB');
                Navigator.pop(ctx);
              },
            ),
            _CurrencyOption(
              currency: 'BYN',
              symbol: '\u{E901}',
              label: 'Белорусский рубль',
              isSelected: currencyProvider.currency == 'BYN',
              useCustomFont: true,
              onTap: () {
                _setCurrency('BYN');
                Navigator.pop(ctx);
              },
            ),
            _CurrencyOption(
              currency: 'KZT',
              symbol: '₸',
              label: 'Казахстанский тенге',
              isSelected: currencyProvider.currency == 'KZT',
              onTap: () {
                _setCurrency('KZT');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Удаление профиля',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Вы уверены, что хотите удалить профиль? '
          'Это действие нельзя отменить.',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Отмена',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: Text(
              'Удалить',
              style: TextStyle(
                color: context.colors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyOption extends StatelessWidget {
  const _CurrencyOption({
    required this.currency,
    required this.symbol,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.useCustomFont = false,
  });
  final String currency;
  final String symbol;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool useCustomFont;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isSelected
            ? context.colors.brandLight
            : context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: context.colors.brand.withValues(alpha: 0.3))
            : null,
      ),
      child: Row(
        children: [
          Text(
            symbol,
            style: TextStyle(
              fontSize: useCustomFont ? 22 : 20,
              fontWeight: FontWeight.w700,
              fontFamily: useCustomFont ? 'NBRB' : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          if (isSelected)
            Icon(Icons.check_circle, color: context.colors.brand, size: 22)
          else
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.colors.textDisabled,
                  width: 2,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
