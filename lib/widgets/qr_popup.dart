import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/checkout/payment_webview_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/auth_service.dart';
import 'package:beauty_rosha/services/loyalty_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
// lib/widgets/qr_popup.dart
import 'package:beauty_rosha/widgets/qr_popup/qr_popup_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// QR-попап для оплаты (СБП/QR).
class QrPopup extends StatefulWidget {
  /// Создаёт попап.
  const QrPopup({super.key});

  /// Показывает попап.
  static void show(BuildContext context) {
    final isLoggedIn = context.read<AuthProvider>().isLoggedIn;
    if (!isLoggedIn) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QrPopup(),
    );
  }

  @override
  State<QrPopup> createState() => _QrPopupState();
}

class _QrPopupState extends State<QrPopup> {
  static const _logTag = 'QrPopup';

  Map<String, dynamic>? _cardData;
  int _bonusBalance = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final bonusProvider = context.read<BonusProvider>();
      final status = await LoyaltyService.getStatus(forceRefresh: true);
      await bonusProvider.loadBalance(forceRefresh: true);
      final bonus = bonusProvider.balance;

      if (!mounted) return;

      setState(() {
        _cardData = status;
        _bonusBalance = bonus;
        _loading = false;
      });

      if (_cardData?['card_number'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'cached_qr_card',
          asString(_cardData!['card_number']) ?? '',
        );
      }
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadData failed', e, st);

      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_qr_card');

      if (!mounted) return;
      setState(() {
        if (cached != null) {
          _cardData = {
            'card_number': cached,
            'has_card': true,
            'status': 'active',
          };
        } else {
          _error = e.toString();
        }
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: ColoredBox(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.8,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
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
                    Expanded(
                      child: _loading
                          ? Center(
                              child: CircularProgressIndicator(
                                color: context.colors.brand,
                              ),
                            )
                          : QrPopupContent(
                              cardData: _cardData,
                              bonusBalance: _bonusBalance,
                              error: _error,
                              onActivateCard: _activateCard,
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _activateCard() async {
    setState(() => _loading = true);

    final result = await LoyaltyService.activate();

    if (result.isFailure) {
      setState(() {
        _loading = false;
        _error = result.errorOrNull?.userMessage ?? 'Ошибка активации';
      });
      return;
    }

    final data = result.valueOrNull ?? const {};

    if (data['need_payment'] == true) {
      await _createPayment();
      return;
    }

    // Успех — перезагружаем данные
    await _loadData();
  }

  Future<void> _createPayment() async {
    final result = await LoyaltyService.createPayment();

    if (result.isFailure) {
      setState(() {
        _loading = false;
        _error = result.errorOrNull?.userMessage ?? 'Ошибка создания платежа';
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _loading = false;
        _error = 'Ошибка создания платежа';
      });
      return;
    }

    final orderId = data['order_id'];
    final paymentMethod = data['payment_method'] ?? 'card';

    // Для invoice (BYN/KZT) — не открываем WebView
    if (paymentMethod == 'invoice') {
      setState(() => _loading = false);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '✅ Заявка на активацию Б·Карты принята!\n'
              'Счет будет направлен на вашу почту в течение 24 часов.',
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 5),
          ),
        );
      }
      return;
    }

    // Для card (RUB) — открываем WebView
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString('remember_token') ?? '';

    // Пробуем из cookies
    if (token.isEmpty) {
      token =
          ApiService.cookies
              ?.split('; ')
              .firstWhere(
                (c) => c.startsWith('remember_token='),
                orElse: () => '',
              )
              .replaceFirst('remember_token=', '') ??
          '';
    }

    // SSOT: AuthService.refreshToken (сохраняет remember_token в prefs)
    final newToken = await AuthService.refreshToken();

    if (newToken != null && newToken.isNotEmpty) {
      token = newToken;
      AppLogger.info(_logTag, 'QR token refreshed');
    } else {
      AppLogger.warning(_logTag, 'QR refresh failed');
    }

    if (token.isEmpty) {
      setState(() => _loading = false);
      if (mounted) {
        showAppleSnackBar(
          context,
          'Ошибка авторизации. Перезайдите в приложение.',
          type: SnackType.error,
        );
      }
      return;
    }

    setState(() => _loading = false);

    if (!mounted) return;

    Navigator.pop(context);

    final url =
        '${ApiService.baseUrl}/api/payment/pay'
        '?order_id=$orderId'
        '&token=$token';

    final paymentResult = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaymentWebViewScreen(
          paymentUrl: url,
          orderId: asInt(orderId) ?? 0,
          authToken: token,
        ),
      ),
    );

    await _loadData();

    if ((paymentResult ?? false) && mounted) {
      showAppleSnackBar(
        context,
        '✅ Б·Карта активирована!',
        type: SnackType.success,
      );
    }
  }
}
