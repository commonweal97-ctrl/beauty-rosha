// lib/screens/auth/call_verification/call_verification_view.dart
part of '../call_verification_screen.dart';

extension _CallVerificationView on _CallVerificationScreenState {
  Widget _buildCallVerificationView(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.dark
            : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.colors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.phone_callback,
                      size: 60,
                      color: context.colors.brand,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Позвоните по номеру телефона',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _callNumber,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brandLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '+7 (980) 304-36-74',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: context.colors.brand,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Звонок будет сброшен после первого гудка — '
                      'вход осуществится автоматически',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    if (_isWaiting) ...[
                      Text(
                        'Ожидание звонка: $_timerText',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _callNumber,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.colors.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Позвонить',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: context.colors.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_isVerifying)
                Positioned.fill(
                  child: ColoredBox(
                    color: context.colors.surfaceAlt,
                    child: _buildVerifyingLoader(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerifyingLoader() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: context.colors.brand,
                ),
              ),
              Center(
                child: Icon(
                  Icons.phone_in_talk,
                  size: 32,
                  color: context.colors.brand.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Проверяем ваш номер',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.phone,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: context.colors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _verifyTimerText,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: context.colors.brand,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Ожидайте подтверждения звонка',
          style: TextStyle(fontSize: 14, color: context.colors.textMuted),
        ),
      ],
    );
  }
}
