class ConnectPayoutAccount {
  const ConnectPayoutAccount({
    required this.status,
    required this.country,
    required this.transferCapabilityStatus,
    required this.supportedCountries,
    required this.publishableKey,
  });

  final String status;
  final String? country;
  final String? transferCapabilityStatus;
  final List<String> supportedCountries;
  final String publishableKey;

  factory ConnectPayoutAccount.fromJson(Map<String, dynamic> json) {
    final status = json['status'];
    final country = json['country'];
    final transferCapabilityStatus = json['transferCapabilityStatus'];
    final supportedCountries = json['supportedCountries'];
    final publishableKey = json['publishableKey'];
    const supportedStatuses = {
      'not_started',
      'pending',
      'action_required',
      'active',
      'closed',
    };

    if (status is! String ||
        !supportedStatuses.contains(status) ||
        (country != null && country is! String) ||
        (transferCapabilityStatus != null &&
            transferCapabilityStatus is! String) ||
        supportedCountries is! List ||
        supportedCountries.any((value) => value is! String) ||
        publishableKey is! String ||
        !publishableKey.startsWith('pk_test_')) {
      throw const FormatException(
        'The server returned an invalid payout account.',
      );
    }

    return ConnectPayoutAccount(
      status: status,
      country: country as String?,
      transferCapabilityStatus: transferCapabilityStatus as String?,
      supportedCountries: supportedCountries.cast<String>(),
      publishableKey: publishableKey,
    );
  }
}
