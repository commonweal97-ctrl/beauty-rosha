// lib/screens/service/service_form.dart
part of 'service_screen.dart';

extension _ServiceScreenForm on _ServiceScreenState {
  Widget _buildForm({
    required bool courierAvailable,
    required String cityName,
    required String courierUnavailableMessage,
  }) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.only(bottom: bottomPadding + 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ServiceHeader(),
                const SizedBox(height: 24),

                SharpeningCarousel(items: _sharpening),
                const SizedBox(height: 24),

                RepairSection(repairs: _repairs),
                CourierDeliverySection(
                  pickupPrice:
                      _courierPrices['pickup']?.toString() ?? 'от 400 руб',
                  pickupNote:
                      _courierPrices['pickupNote']?.toString() ??
                      '0 руб при заказе от 2 000 руб',
                  deliveryPrice:
                      _courierPrices['delivery']?.toString() ?? 'от 400 руб',
                  deliveryNote:
                      _courierPrices['deliveryNote']?.toString() ??
                      '0 руб при заказе от 2 000 руб',
                  combinedPrice:
                      _courierPrices['combined']?.toString() ?? '800 руб',
                  combinedNote: _courierNote(),
                ),
                const SizedBox(height: 24),

                const MapSection(),
                const SizedBox(height: 24),

                Container(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Вызвать курьера',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: context.colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_courierAddress.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              CourierAddressBox(
                                address: _courierAddress,
                                onChange: _openAddressMap,
                              ),
                            ],
                            if (courierAvailable) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: context.colors.border,
                                  ),
                                ),
                                child: Text(
                                  'Вы можете вызвать курьера для забора или '
                                  'доставки оборудования и инструмента.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                            if (courierAvailable &&
                                _courierAddress.isNotEmpty &&
                                _loadingDates)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: context.colors.brand,
                                  ),
                                ),
                              )
                            else if (courierAvailable &&
                                _courierAddress.isNotEmpty &&
                                _dates.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              DateChips(
                                dates: _dates,
                                selected: _selectedDate,
                                onSelect: _selectDate,
                              ),
                              const SizedBox(height: 12),
                              TimeChips(
                                times: _availableTimes,
                                selected: _selectedTime,
                                onSelect: _selectTime,
                              ),
                            ],
                            if (courierAvailable) ...[
                              const SizedBox(height: 16),
                              AgreementCheckbox(
                                agreed: _agreed,
                                onChanged: _setAgreed,
                              ),
                            ],
                            if (!courierAvailable)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: context.colors.brand.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  courierUnavailableMessage.isNotEmpty
                                      ? courierUnavailableMessage
                                      : 'Курьер недоступен по этому адресу',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: context.colors.brand,
                                  ),
                                ),
                              )
                            else ...[
                              const SizedBox(height: 16),
                              CourierSubmitButton(
                                addressEmpty: _courierAddress.isEmpty,
                                agreed: _agreed,
                                loading: _loading,
                                onAddress: _openAddressMap,
                                onSubmit: _submit,
                                disabled: _selectedTime == null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                PhoneLink(
                  phone: asString(_contact['phone']) ?? '+7 (920) 844-77-32',
                  phoneLink: asString(_contact['phoneLink']) ?? '+79208447732',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
