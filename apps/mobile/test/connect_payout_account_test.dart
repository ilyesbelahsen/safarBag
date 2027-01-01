import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/payments/connect_payout_account.dart';

void main() {
  const accountJson = {
    'status': 'action_required',
    'country': 'FR',
    'transferCapabilityStatus': 'restricted',
    'supportedCountries': ['FR', 'MA'],
    'publishableKey': 'pk_test_example',
  };

  test('parses the transfer account status and country configuration', () {
    final account = ConnectPayoutAccount.fromJson(accountJson);

    expect(account.status, 'action_required');
    expect(account.country, 'FR');
    expect(account.transferCapabilityStatus, 'restricted');
    expect(account.supportedCountries, ['FR', 'MA']);
  });

  test('rejects live-mode publishable keys', () {
    expect(
      () => ConnectPayoutAccount.fromJson({
        ...accountJson,
        'publishableKey': 'pk_live_example',
      }),
      throwsFormatException,
    );
  });

  test('rejects unknown payout states', () {
    expect(
      () =>
          ConnectPayoutAccount.fromJson({...accountJson, 'status': 'unknown'}),
      throwsFormatException,
    );
  });
}
