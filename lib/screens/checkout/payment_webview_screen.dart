// lib/screens/checkout/payment_webview_screen.dart
import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/common/cancel_payment_dialog.dart';
import 'package:beauty_rosha/widgets/network_error_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// WebView оплаты (Яндекс Пэй/СБП, §2.4).
class PaymentWebViewScreen extends StatefulWidget {
  /// Создаёт экран.
  const PaymentWebViewScreen({
    required this.paymentUrl,
    required this.orderId,
    super.key,
    this.authToken,
    this.baseUrl = ApiConfig.baseUrl,
  });

  /// URL оплаты.
  final String paymentUrl;

  /// ID заказа.
  final int orderId;

  /// Токен авторизации.
  final String? authToken;

  /// Базовый URL.
  final String baseUrl;

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  // reason: nullable до onWebViewCreated / если WebView не создался
  // ignore: use_late_for_private_fields_and_variables
  InAppWebViewController? _controller;
  // reason: nullable, создаётся в _openSafari (null до открытия)
  // ignore: use_late_for_private_fields_and_variables
  ChromeSafariBrowser? _safariBrowser;
  bool _isLoading = true;
  bool _paymentCompleted = false;
  bool _isOpeningBankApp = false;
  bool _waitingForBankReturn = false;
  bool _useSafariBrowser = false;
  bool _safariOpened = false;
  bool _disposed = false;
  bool _networkErrorShown = false;
  Timer? _statusCheckTimer;
  int _statusCheckAttempts = 0;
  static const int _maxStatusChecks = 90;
  static const Duration _statusCheckInterval = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();

    if (widget.paymentUrl.contains('podeli') ||
        widget.paymentUrl.contains('yandex-pay')) {
      _useSafariBrowser = true;
      _startStatusCheck(); // Запускаем polling статуса
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        if (mounted && !_disposed) _openInSafari();
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _statusCheckTimer?.cancel();
    // 🔥 Уничтожаем нативный WKWebView (иначе recreating_view на iOS)
    final c = _controller;
    _controller = null;
    c?.dispose();
    // _safeCloseBrowser() не вызываем — Safari-шторка уже закрыта
    super.dispose();
  }

  bool _isBankDeepLink(String url) {
    if (url.contains('qr.nspk.ru')) return true;
    if (url.contains('sbp.nspk.ru')) return true;

    final bankSchemes = [
      'sberbank://',
      'sbp://',
      'tbanksbp://',
      'tinkoffbank://',
      'openbank://',
      'vtb://',
      'alfa://',
      'raiffeisen://',
      'gazprombank://',
      'psb://',
      'rshb://',
      'mirpay://',
    ];

    for (final scheme in bankSchemes) {
      if (url.startsWith(scheme)) return true;
    }

    if (url.contains('://') && url.toLowerCase().contains('bank')) {
      final scheme = url.split('://').first;
      if (scheme != 'http' && scheme != 'https') return true;
    }

    return false;
  }

  /// 🔥 Вызывает наш попап NetworkErrorBanner
  void _showNetworkError() {
    if (_networkErrorShown || _disposed || !mounted) return;
    _networkErrorShown = true;

    NetworkErrorBanner.show(
      context,
      isBlocking: true,
      onRetry: () {
        _networkErrorShown = false;
        // Перезагружаем страницу оплаты
        if (_controller != null) {
          _controller!.loadUrl(
            urlRequest: URLRequest(url: WebUri(widget.paymentUrl)),
          );
        }
      },
    );

    // Сбрасываем флаг после закрытия
    Future<void>.delayed(const Duration(seconds: 2), () {
      _networkErrorShown = false;
    });
  }

  Future<void> _openInSafari() async {
    if (_safariOpened || _disposed) return;
    _safariOpened = true;

    try {
      _safariBrowser = ChromeSafariBrowser();

      await _safariBrowser!.open(
        url: WebUri(widget.paymentUrl),
        settings: ChromeSafariBrowserSettings(
          toolbarBackgroundColor: Colors.white,
          preferredBarTintColor: context.colors.brand,
          preferredControlTintColor: context.colors.brand,
        ),
      );

      _safariOpened = false;
      await _checkOrderStatus();

      // 🔥 После закрытия Safari НЕ закрываем экран.
      // Polling (в _checkStatus) сам проверит статус и перекинет
      // на ThankYouScreen,
      // если оплата прошла.
    } on Exception catch (_) {
      _safariOpened = false;
      if (mounted && !_disposed) {
        setState(() => _useSafariBrowser = false);
      }
    }
  }

  Future<void> _openExternalApp(String url) async {
    if (_isOpeningBankApp) return;
    _isOpeningBankApp = true;
    _waitingForBankReturn = true;
    _startStatusCheck();

    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } on Exception catch (e) {
      debugPrint('[PAY] openExternalApp failed: $e');
    } finally {
      _isOpeningBankApp = false;
    }
  }

  void _startStatusCheck() {
    _statusCheckAttempts = 0;
    _statusCheckTimer?.cancel();
    _statusCheckTimer = Timer.periodic(_statusCheckInterval, (_) {
      _checkOrderStatus();
    });
    _checkOrderStatus();
  }

  void _stopStatusCheck() {
    _statusCheckTimer?.cancel();
    _statusCheckTimer = null;
    if (mounted && !_disposed) ScaffoldMessenger.of(context).clearSnackBars();
  }

  Future<void> _checkOrderStatus() async {
    if (_paymentCompleted || _disposed) {
      _stopStatusCheck();
      return;
    }
    if (_statusCheckAttempts >= _maxStatusChecks) {
      _stopStatusCheck();
      return;
    }
    _statusCheckAttempts++;

    try {
      // Единая проверка статуса оплаты для онлайн-методов (включая Модульбанк)
      final isYandexPay = widget.paymentUrl.contains('yandex-pay');
      final endpoint = isYandexPay
          ? '/api/payment/yandex-pay-check-status'
          : '/api/payment/check-status';

      final uri = Uri.parse('${widget.baseUrl}$endpoint').replace(
        queryParameters: {
          'order_id': widget.orderId.toString(),
          'token': widget.authToken ?? '',
        },
      );
      // 🔥 Передаем remember_token в заголовке Cookie для авторизации
      final headers = <String, String>{'Accept': 'application/json'};
      if (widget.authToken != null && widget.authToken!.isNotEmpty) {
        headers['Cookie'] = 'remember_token=${widget.authToken}';
      }

      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data =
            (json.decode(response.body) as Map<String, dynamic>?) ??
            <String, dynamic>{};
        // Наш API yandex-pay-check-status возвращает
        // {"success": true, "status": "paid"}
        // а /api/orders/status может возвращать payment_status
        final paymentStatus = data['status'] ?? data['payment_status'] ?? '';
        final orderStatus = data['order_status'] ?? '';

        if (paymentStatus == 'paid' ||
            paymentStatus == 'completed' ||
            paymentStatus == 'processing' ||
            orderStatus == 'processing' ||
            orderStatus == 'completed') {
          _onPaymentConfirmed();
          return;
        }
        if (paymentStatus == 'failed' ||
            paymentStatus == 'cancelled' ||
            orderStatus == 'cancelled') {
          _onPaymentFailed();
          return;
        }
      }
    } on Exception catch (e) {
      debugPrint('[PAY] checkOrderStatus failed: $e');
      // Используем print, чтобы лог точно появился в терминале
    }
  }

  void _onPaymentConfirmed() {
    if (_paymentCompleted || _disposed) return;
    _paymentCompleted = true;
    _waitingForBankReturn = false;
    _stopStatusCheck();

    _showReviewIfNeeded();

    if (mounted && !_disposed) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_disposed) Navigator.of(context).pop(true);
      });
    }
  }

  void _onPaymentFailed() {
    if (_paymentCompleted || _disposed) return;
    _paymentCompleted = true;
    _waitingForBankReturn = false;
    _stopStatusCheck();

    if (mounted && !_disposed) {
      Future<void>.delayed(const Duration(seconds: 1), () {
        if (mounted && !_disposed) Navigator.of(context).pop(false);
      });
    }
  }

  Future<void> _showReviewIfNeeded() async {}

  void _checkPaymentSuccess(String url) {
    if (_paymentCompleted) return;
    final isSuccess =
        url.contains('/thank-you') && url.contains('paid=1') ||
        url.contains('pay.modulbank.ru/success') ||
        url.contains('transaction_id=') && url.contains('success') ||
        url.contains('/profile/orders') && url.contains('paid=') ||
        url.contains('podeli-success') && url.contains('order_id=');
    if (isSuccess) {
      _paymentCompleted = true;
      _stopStatusCheck();

      _showReviewIfNeeded();

      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_disposed) Navigator.of(context).pop(true);
      });
    }
  }

  Future<bool> _verifyPaidBeforeExit() async {
    try {
      final isYandexPay = widget.paymentUrl.contains('yandex-pay');
      final primaryEndpoint = isYandexPay
          ? '/api/payment/yandex-pay-check-status'
          : '/api/payment/check-status';

      final headers = <String, String>{'Accept': 'application/json'};
      if (widget.authToken != null && widget.authToken!.isNotEmpty) {
        headers['Cookie'] = 'remember_token=${widget.authToken}';
      }

      for (final ep in [primaryEndpoint, '/api/orders/status']) {
        final uri = Uri.parse('${widget.baseUrl}$ep').replace(
          queryParameters: {
            'order_id': widget.orderId.toString(),
            'token': widget.authToken ?? '',
          },
        );
        final resp = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 3));
        if (resp.statusCode == 200) {
          final raw =
              (json.decode(resp.body) as Map<String, dynamic>?) ??
              <String, dynamic>{};
          final nested = raw['data'] is Map
              ? raw['data'] as Map
              : const <String, dynamic>{};
          final pStatus =
              (raw['status'] ??
                      raw['payment_status'] ??
                      nested['status'] ??
                      nested['payment_status'] ??
                      '')
                  .toString();
          final oStatus = (raw['order_status'] ?? nested['order_status'] ?? '')
              .toString();
          if (pStatus == 'paid' ||
              pStatus == 'completed' ||
              pStatus == 'captured' ||
              pStatus == 'processing' ||
              oStatus == 'processing' ||
              oStatus == 'completed') {
            return true;
          }
        }
      }
    } on Exception catch (_) {}
    return false;
  }

  void _showCancelDialog() {
    if (_disposed || !mounted) return;

    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          CancelPaymentDialog(isWaitingForBank: _waitingForBankReturn),
    ).then((result) async {
      if (!mounted || _disposed) return;
      if (result ?? false) {
        _stopStatusCheck();
        final alreadyPaid = await _verifyPaidBeforeExit();
        if (!mounted || _disposed) return;
        if (alreadyPaid) {
          _paymentCompleted = true;
          Navigator.pop(context, true);
        } else {
          Navigator.pop(context, false);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (!_paymentCompleted) _showCancelDialog();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            _waitingForBankReturn ? 'Оплата в банке...' : 'Оплата',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          leading: IconButton(
            icon: Icon(Icons.close, color: context.colors.textPrimary),
            onPressed: () {
              if (!_paymentCompleted) _showCancelDialog();
            },
          ),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: Stack(
          children: [
            if (_useSafariBrowser || widget.paymentUrl.contains('yandex-pay'))
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: context.colors.brand,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Открываем страницу оплаты...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Если окно не открылось, нажмите кнопку ниже',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _openInSafari,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Открыть страницу оплаты',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(widget.paymentUrl)),
                // #1: белый фон body (Модульбанк — серый body,
                // inject ДО отрисовки)
                initialUserScripts: UnmodifiableListView<UserScript>([
                  UserScript(
                    source: '''
                      (function() {
                        var css = 'html, body { background-color: #FFFFFF !important; }';
                        var style = document.createElement('style');
                        style.type = 'text/css';
                        style.appendChild(document.createTextNode(css));
                        (document.head || document.documentElement).appendChild(style);
                      })();
                    ''',
                    injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                  ),
                ]),
                initialSettings: InAppWebViewSettings(
                  useShouldOverrideUrlLoading: true,
                  useOnDownloadStart: true,
                  supportZoom: false,
                  mediaPlaybackRequiresUserGesture: false,
                  allowsInlineMediaPlayback: true,
                ),
                onWebViewCreated: (controller) {
                  _controller = controller;
                },
                onLoadStart: (controller, url) async {
                  if (!_isOpeningBankApp) setState(() => _isLoading = true);
                  // #3: быстрая проверка при возврате (НЕ ждём onLoadStop)
                  final u = url?.toString() ?? '';
                  final isReturn =
                      u.contains('/checkout') ||
                      u.contains('/thank-you') ||
                      u.contains('podeli-success') ||
                      u.contains('modulbank.ru/success') ||
                      u.contains('/profile/orders');
                  if (isReturn && !_paymentCompleted && !_disposed && mounted) {
                    final paid = await _verifyPaidBeforeExit();
                    if (paid && mounted && !_disposed && !_paymentCompleted) {
                      _onPaymentConfirmed();
                    }
                  }
                },
                onLoadStop: (controller, url) async {
                  if (!_isOpeningBankApp) setState(() => _isLoading = false);
                  // #1: белый фон body (Модульбанк — серый body)
                  await controller.evaluateJavascript(
                    source: '''
                    (function() {
                      if (document.body) {
                        document.body.style.backgroundColor = '#FFFFFF';
                      }
                      if (document.documentElement) {
                        document.documentElement.style.backgroundColor = '#FFFFFF';
                      }
                    })();
                  ''',
                  );
                  _checkPaymentSuccess(url?.toString() ?? '');
                  // #2: авто-проверка после возврата
                  // (URL не success, но заказ уже оплачен)
                  if (!_paymentCompleted && !_disposed && mounted) {
                    final paid = await _verifyPaidBeforeExit();
                    if (paid && mounted && !_disposed && !_paymentCompleted) {
                      _onPaymentConfirmed();
                    }
                  }
                },
                shouldOverrideUrlLoading: (controller, navigationAction) async {
                  final url = navigationAction.request.url?.toString() ?? '';
                  _checkPaymentSuccess(url);
                  if (_isBankDeepLink(url) && !_isOpeningBankApp) {
                    unawaited(_openExternalApp(url));
                    return NavigationActionPolicy.CANCEL;
                  }
                  return NavigationActionPolicy.ALLOW;
                },
                onReceivedError: (controller, request, error) {
                  // 🔥 Показываем наш попап при ошибке DNS
                  if (error.type == WebResourceErrorType.HOST_LOOKUP) {
                    _showNetworkError();
                  }
                },
                onReceivedServerTrustAuthRequest:
                    (controller, challenge) async {
                      return ServerTrustAuthResponse(
                        action: ServerTrustAuthResponseAction.PROCEED,
                      );
                    },
              ),
            if (_isLoading && !_useSafariBrowser && !_isOpeningBankApp)
              Center(
                child: CircularProgressIndicator(
                  color: context.colors.brand,
                  strokeWidth: 3,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
