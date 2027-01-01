import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../core/api_failure.dart';
import '../payments/connect_payout_account_repository.dart';
import '../payments/stripe_connect_bridge.dart';

class PayoutMethodTile extends ConsumerStatefulWidget {
  const PayoutMethodTile({super.key});

  @override
  ConsumerState<PayoutMethodTile> createState() => _PayoutMethodTileState();
}

class _PayoutMethodTileState extends ConsumerState<PayoutMethodTile> {
  bool _isStarting = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final status = ref.watch(connectPayoutAccountStatusProvider);

    return ListTile(
      key: const Key('profile-payout-method'),
      leading: const Icon(AppIcons.bank),
      title: Text(strings.payoutMethod),
      subtitle: status.when(
        data: (account) => Text(_statusLabel(strings, account.status)),
        loading: () => Text(strings.loading),
        error: (_, _) => Text(strings.payoutStatusUnavailable),
      ),
      trailing: _isStarting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(AppIcons.forward(context)),
      onTap: _isStarting ? null : _startOnboarding,
    );
  }

  String _statusLabel(AppLocalizations strings, String status) =>
      switch (status) {
        'not_started' => strings.payoutStatusNotStarted,
        'pending' => strings.payoutStatusPending,
        'action_required' => strings.payoutStatusActionRequired,
        'active' => strings.payoutStatusActive,
        'closed' => strings.payoutStatusClosed,
        _ => strings.payoutStatusUnavailable,
      };

  Future<void> _startOnboarding() async {
    setState(() => _isStarting = true);
    final strings = AppLocalizations.of(context);
    try {
      final repository = ref.read(connectPayoutAccountRepositoryProvider);
      var account = await repository.getStatus();
      if (account.status == 'not_started') {
        final country =
            account.country ??
            await _chooseCountry(strings, account.supportedCountries);
        if (country == null) return;
        account = await repository.createAccount(country);
      }

      await StripeConnectBridge.presentAccountOnboarding(
        publishableKey: account.publishableKey,
        fetchClientSecret: repository.createOnboardingSession,
      );
      if (mounted) {
        ref.invalidate(connectPayoutAccountStatusProvider);
      }
    } on ApiFailure {
      _showFailure(strings);
    } on PlatformException {
      _showFailure(strings);
    } on MissingPluginException {
      _showFailure(strings);
    } on FormatException {
      _showFailure(strings);
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  Future<String?> _chooseCountry(
    AppLocalizations strings,
    List<String> countries,
  ) {
    if (countries.isEmpty) {
      _showFailure(strings);
      return Future.value(null);
    }

    var selectedCountry = countries.first;
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(strings.payoutCountryTitle),
          content: DropdownButtonFormField<String>(
            initialValue: selectedCountry,
            decoration: InputDecoration(labelText: strings.payoutCountryLabel),
            items: countries
                .map(
                  (country) =>
                      DropdownMenuItem(value: country, child: Text(country)),
                )
                .toList(growable: false),
            onChanged: (country) {
              if (country != null) {
                setDialogState(() => selectedCountry = country);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedCountry),
              child: Text(strings.payoutContinue),
            ),
          ],
        ),
      ),
    );
  }

  void _showFailure(AppLocalizations strings) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(strings.payoutSetupFailed)));
  }
}
