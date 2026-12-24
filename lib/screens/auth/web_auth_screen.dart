import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/app_auth_service.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Экран входа через сайт (web-auth).
///
/// 1. POST /api/auth/app-init → {state, confirm_url}
/// 2. Открывает WebView → confirm_url (пользователь подтверждает вход на сайте)
/// 3. Поллит /api/auth/app-poll?state=... каждые 3 сек
/// 4. При confirmed — возвращает {remember_token, user} через Navigator.pop
class WebAuthScreen extends StatefulWidget {
  /// Создаёт [WebAuthScreen].
  const WebAuthScreen({super.key});

  @override
  State<WebAuthScreen> createState() => _WebAuthScreenState();
}

class _WebAuthScreenState extends State<WebAuthScreen> {
  static const _logTag = 'WebAuthScreen';
  static const _pollInterval = Duration(seconds: 3);
  static const _maxPollTime = Duration(minutes: 10);

  late String? _state;
  late String? _confirmUrl;
  String? _error;
  bool _loading = true;
  bool _confirmed = false;
  Timer? _pollTimer;
  DateTime? _startedAt;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final deviceId = await _buildDeviceId();
      // SSOT: AppAuthService.appInit (Result<Map>)
      final initResp = await AppAuthService.appInit(
        deviceId: deviceId,
        deviceName: _deviceName(),
      );
      if (initResp.isFailure) {
        throw Exception(initResp.errorOrNull?.message ?? 'Ошибка init');
      }
      final d = initResp.valueOrNull?['data'];
      final state = d is Map ? d['state'] as String? : null;
      final confirmUrl = d is Map ? d['confirm_url'] as String? : null;
      if (state == null || confirmUrl == null) {
        throw Exception('Сервер не вернул ссылку');
      }
      _state = state;
      _confirmUrl = confirmUrl;
      _startedAt = DateTime.now();

      if (!mounted) return;
      setState(() {
        _loading = false;
      });

      _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'init failed', e, st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Не удалось начать вход через сайт. Попробуйте снова.';
      });
    }
  }

  Future<void> _poll() async {
    if (_confirmed || _state == null) return;
    if (_startedAt != null &&
        DateTime.now().difference(_startedAt!) > _maxPollTime) {
      _pollTimer?.cancel();
      if (!mounted) return;
      setState(() => _error = 'Время ожидания истекло. Попробуйте снова.');
      return;
    }

    try {
      // SSOT: AppAuthService.appPoll (Result<Map>)
      final pollResp = await AppAuthService.appPoll(_state!);
      if (pollResp.isFailure) return;
      final d = pollResp.valueOrNull?['data'];
      if (d is! Map) return;
      final status = d['status'] as String?;

      if (status == 'confirmed') {
        _confirmed = true;
        _pollTimer?.cancel();
        final token = d['remember_token'] as String?;
        if (token == null || token.isEmpty) {
          if (!mounted) return;
          setState(() => _error = 'Сервер не вернул токен');
          return;
        }
        await ApiService.setCookie('remember_token=$token');
        if (!mounted) return;
        Navigator.of(
          context,
        ).pop(<String, dynamic>{'remember_token': token, 'user': d['user']});
      } else if (status == 'expired') {
        _pollTimer?.cancel();
        if (!mounted) return;
        setState(() => _error = 'Ссылка истекла. Попробуйте снова.');
      }
    } on Exception catch (_) {
      // Тихо — следующий poll через 3 сек
    }
  }

  String _deviceName() {
    // Простое имя — модель можно уточнить через device_info_plus
    return 'Android-устройство';
  }

  Future<String> _buildDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    const key = 'web_auth_device_id';
    var id = prefs.getString(key);
    if (id == null || id.isEmpty) {
      id =
          'dev_${DateTime.now().millisecondsSinceEpoch}_'
          '${DateTime.now().microsecond}';
      await prefs.setString(key, id);
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Вход через сайт',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: context.colors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _loading = true;
                    });
                    _start();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Попробовать снова',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(_confirmUrl!)),
      initialSettings: InAppWebViewSettings(
        useShouldOverrideUrlLoading: true,
        mediaPlaybackRequiresUserGesture: false,
        transparentBackground: true,
        isInspectable: true,
      ),
    );
  }
}
