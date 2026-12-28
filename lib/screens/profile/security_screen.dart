// lib/screens/profile/security_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/profile/widgets/security_password_card.dart';
import 'package:beauty_rosha/screens/profile/widgets/security_password_sheet.dart';
import 'package:beauty_rosha/screens/profile/widgets/security_pin_setup_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/security_quick_login_card.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Экран безопасности (PIN, биометрия).
class SecurityScreen extends StatefulWidget {
  /// Создаёт экран.
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  static const _logTag = 'SecurityScreen';

  bool _hasPin = false;
  bool _hasBiometric = false;
  bool _hasPassword = false;
  bool _isLoading = true;
  bool _biometricInProgress = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final statusResult = await ApiService.getSecurityStatus();
      final passwordResult = await ApiService.get(
        '/api/security/password-status',
      );

      if (!mounted) return;

      if (statusResult.isSuccess) {
        final data = statusResult.valueOrNull?['data'];
        if (data is Map) {
          _hasPin = data['has_pin'] == true;
        }
      } else {
        AppLogger.warning(
          _logTag,
          'getSecurityStatus failed: '
          '${statusResult.errorOrNull?.message}',
        );
      }

      if (passwordResult.isSuccess) {
        final data = passwordResult.valueOrNull?['data'];
        if (data is Map) {
          _hasPassword = data['has_password'] == true;
        }
      } else {
        AppLogger.warning(
          _logTag,
          'password-status failed: '
          '${passwordResult.errorOrNull?.message}',
        );
      }

      final localAuth = LocalAuthentication();
      final canCheck = await localAuth.canCheckBiometrics;
      final available = await localAuth.getAvailableBiometrics();
      final deviceHasBiometric = canCheck && available.isNotEmpty;

      final prefs = await SharedPreferences.getInstance();
      final biometricEnabled = prefs.getBool('biometric_enabled') ?? false;

      if (!mounted) return;
      _hasBiometric = deviceHasBiometric && biometricEnabled;
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadData failed', e, st);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _toggleBiometric(bool enable) async {
    if (enable) {
      setState(() => _biometricInProgress = true);
      try {
        final auth = LocalAuthentication();
        final ok = await auth.authenticate(
          localizedReason: 'Включить вход по биометрии',
          persistAcrossBackgrounding: true,
        );
        if (ok && mounted) {
          setState(() => _hasBiometric = true);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('biometric_enabled', true);
        }
      } on Exception catch (e) {
        AppLogger.warning(_logTag, 'biometric authenticate failed', e);
        if (mounted) setState(() => _hasBiometric = false);
      } finally {
        if (mounted) setState(() => _biometricInProgress = false);
      }
    } else {
      setState(() => _hasBiometric = false);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_enabled', false);
    }
  }

  void _showPinSetup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SecurityPinSetupScreen(
          onPinSet: (String pin) async {
            final result = await ApiService.post('/api/security/setup-pin', {
              'pin_code': pin,
              'confirm_pin': pin,
            });
            if (result.isFailure) {
              AppLogger.warning(
                _logTag,
                'setup-pin failed: ${result.errorOrNull?.message}',
              );
              return;
            }
            if (mounted) setState(() => _hasPin = true);
          },
        ),
      ),
    );
  }

  void _showPasswordDialog() {
    showSecurityPasswordSheet(
      context: context,
      hasPassword: _hasPassword,
      onPasswordSet: () {
        if (mounted) setState(() => _hasPassword = true);
      },
    );
  }

  Future<void> _deletePassword() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Удаление пароля'),
        content: const Text('Вы уверены, что хотите удалить пароль?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Отмена',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    if (!mounted) return;

    final result = await ApiService.post('/api/security/delete-password', {});

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'delete-password failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    setState(() => _hasPassword = false);
  }

  void _onPinChanged(bool v) {
    if (v) {
      _showPinSetup();
    } else {
      ApiService.post('/api/security/setup-pin', {'disable': true}).then((
        result,
      ) {
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'disable-pin failed: '
            '${result.errorOrNull?.message}',
          );
        }
      });
      setState(() => _hasPin = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      appBar: AppBar(
        title: const Text(
          'Безопасный вход',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: context.colors.brand,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SecurityQuickLoginCard(
                  hasPin: _hasPin,
                  hasBiometric: _hasBiometric,
                  biometricInProgress: _biometricInProgress,
                  onPinChanged: _onPinChanged,
                  onBiometricChanged: _biometricInProgress
                      ? null
                      : _toggleBiometric,
                ),
                const SizedBox(height: 16),
                SecurityPasswordCard(
                  hasPassword: _hasPassword,
                  onEdit: _showPasswordDialog,
                  onDelete: _deletePassword,
                ),
              ],
            ),
    );
  }
}
