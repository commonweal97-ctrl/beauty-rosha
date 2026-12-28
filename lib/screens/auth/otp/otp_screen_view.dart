// lib/screens/auth/otp/otp_screen_view.dart
part of '../otp_screen.dart';

extension _OtpScreenView on _OtpScreenState {
  Widget _buildOtpView(BuildContext context) {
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Подтверждение',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Код отправлен на ',
                        style: TextStyle(
                          fontSize: 15,
                          color: context.colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      TextSpan(
                        text: _maskedEmail(widget.email),
                        style: TextStyle(
                          fontSize: 15,
                          color: context.colors.brand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                if (widget.isRegistration)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => RegisterScreen(
                              identifier: widget.email,
                              type: 'email',
                              prefillData: {
                                'first_name': widget.firstName,
                                'last_name': widget.lastName,
                                'phone': widget.phone,
                              },
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Изменить email',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.brand,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 8.0;
                    const cells = 6;
                    const totalSpacing = spacing * (cells - 1);
                    final cellWidth =
                        (constraints.maxWidth - totalSpacing) / cells;
                    final cellHeight = cellWidth * (56 / 48);
                    final fontSize = cellWidth * 0.5;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(cells, (index) {
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index < cells - 1 ? spacing : 0,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: SizedBox(
                              width: cellWidth,
                              height: cellHeight,
                              child: TextField(
                                controller: _controllers[index],
                                focusNode: _focusNodes[index],
                                textAlign: TextAlign.center,
                                maxLength: 1,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                onChanged: (value) => _onChanged(index, value),
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  counterText: '',
                                  filled: true,
                                  fillColor: context.colors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: _error != null
                                          ? context.colors.error
                                          : context.colors.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: context.colors.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: context.colors.brand,
                                      width: 2,
                                    ),
                                  ),
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: context.colors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: (_code.length == 6 && !_isLoading)
                        ? _verify
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      disabledBackgroundColor: context.colors.brand.withValues(
                        alpha: 0.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Подтвердить код',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: widget.phone.isNotEmpty
                      ? () {
                          Navigator.push<bool>(
                            context,
                            MaterialPageRoute<bool>(
                              builder: (_) => CallVerificationScreen(
                                phone: widget.phone,
                                userId: widget.userId,
                                email: widget.email,
                                isRegistration: widget.isRegistration,
                                firstName: widget.firstName,
                                lastName: widget.lastName,
                              ),
                            ),
                          ).then((verified) {
                            if ((verified ?? false) && context.mounted) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                            }
                          });
                        }
                      : null,
                  icon: const Icon(Icons.phone_callback, size: 22),
                  label: const Text(
                    'Подтвердить по звонку',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_canResend)
                  GestureDetector(
                    onTap: _resendOtp,
                    child: Text(
                      'Отправить код повторно',
                      style: TextStyle(
                        fontSize: 15,
                        color: context.colors.brand,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Text(
                    'Отправить код повторно через $_timerText',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textDisabled,
                    ),
                  ),
                const SizedBox(height: 12),
                if (!widget.isRegistration)
                  TextButton(
                    onPressed: () {},
                    child: Text(
                      'Войти по паролю',
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
