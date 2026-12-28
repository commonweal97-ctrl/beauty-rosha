// lib/screens/checkout/widgets/courier_address/courier_address_map.dart
part of '../courier_address_screen.dart';

extension _CourierAddressMapBuilder on _CourierAddressScreenState {
  Widget _buildMapAndForm(double bottomInset) {
    final address = _addressController.text.trim();
    final isValid = address.length >= 5;

    return Column(
      children: [
        // Карта — скрывается при фокусе
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: _isAddressFocused
              ? 0
              : MediaQuery.of(context).size.height * 0.40,
          width: double.infinity,
          child: _isAddressFocused
              ? const SizedBox.shrink()
              : Stack(
                  children: [
                    BaseMap(
                      initialCenter: LatLng(
                        widget.userLatitude ?? 53.23,
                        widget.userLongitude ?? 34.32,
                      ),
                      initialZoom: widget.userLatitude != null ? 16 : 14,
                      onMapReady: (c) => _mapController = c,
                      onMapEvent: (e) {
                        if (e.source == MapEventSource.mapController) return;
                        if (_selectedLatLng != null) {
                          _clearSelectedLatLng();
                        }
                        _onMapEvent(e);
                      },
                      markers: [
                        if (_selectedLatLng != null)
                          buildRedPinMarker(_selectedLatLng!),
                      ],
                    ),

                    // Пин — с FittedBox для предотвращения overflow
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: context.colors.brand,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 2,
                              height: 18,
                              color: context.colors.brand,
                            ),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Зум
                    Positioned(
                      right: 16,
                      top: 16,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.colors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ZoomButton(
                              icon: Icons.add,
                              onTap: () => _mapController?.move(
                                _mapController?.camera.center ??
                                    const LatLng(53.23, 34.32),
                                (_mapController?.camera.zoom ?? 14) + 1,
                              ),
                            ),
                            Container(
                              height: 1,
                              color: context.colors.surfaceAlt,
                            ),
                            _ZoomButton(
                              icon: Icons.remove,
                              onTap: () => _mapController?.move(
                                _mapController?.camera.center ??
                                    const LatLng(53.23, 34.32),
                                (_mapController?.camera.zoom ?? 14) - 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Геолокация
                    Positioned(
                      right: 16,
                      bottom: 24,
                      child: GestureDetector(
                        onTap: _isLocating ? null : _moveToUserLocation,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: context.colors.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Center(
                            child: _isLocating
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: context.colors.brand,
                                    ),
                                  )
                                : SvgPicture.asset(
                                    'assets/icons/cursor-svgrepo-com.svg',
                                    width: 22,
                                    height: 22,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),

        // Форма
        Expanded(
          child: SingleChildScrollView(
            child: Container(
              color: context.colors.surface,
              padding: EdgeInsets.only(
                bottom: bottomInset > 0 ? bottomInset + 20 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Заголовок
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'Адрес доставки',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),

                  // Поле адреса
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _addressController,
                          focusNode: _addressFocus,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: context.colors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Улица, дом, корпус, строение',
                            hintStyle: TextStyle(
                              fontSize: 15,
                              color: context.colors.textMuted,
                              fontWeight: FontWeight.w400,
                            ),
                            filled: true,
                            fillColor: _addressError
                                ? context.colors.error.withValues(alpha: 0.1)
                                : context.colors.surfaceAlt,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: _addressError
                                  ? BorderSide(
                                      color: context.colors.brand,
                                      width: 1.5,
                                    )
                                  : BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: _addressError
                                  ? BorderSide(
                                      color: context.colors.brand,
                                      width: 1.5,
                                    )
                                  : BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: context.colors.brand,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                          ),
                        ),

                        // Текст ошибки
                        if (_addressError)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.colors.error.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _errorText,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.brand,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Подсказки
                  if (_showSuggestions && !_addressError)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      constraints: const BoxConstraints(maxHeight: 220),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(color: context.colors.surfaceAlt),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        color: Colors.transparent,
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _suggestions.length,
                          itemBuilder: (_, i) => ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Icon(
                              Icons.location_on_outlined,
                              size: 20,
                              color: context.colors.textDisabled,
                            ),
                            title: Text(
                              _suggestions[i]['value'] as String,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              _selectSuggestion(_suggestions[i]);
                            },
                          ),
                        ),
                      ),
                    ),

                  // Кнопка
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isValid ? _confirmAddress : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.colors.brand,
                          disabledBackgroundColor: context.colors.brand,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Продолжить',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        child: Icon(icon, size: 22, color: context.colors.textPrimary),
      ),
    );
  }
}
