import 'dart:async';

import 'package:flutter/services.dart';

class StripeConnectBridge {
  static const MethodChannel _channel = MethodChannel(
    'com.safarbag/stripe_connect',
  );

  static Future<void> presentAccountOnboarding({
    required String publishableKey,
    required Future<String> Function() fetchClientSecret,
  }) async {
    final onboardingFinished = Completer<void>();
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'fetchAccountSession':
          return fetchClientSecret();
        case 'onboardingFinished':
          if (!onboardingFinished.isCompleted) {
            onboardingFinished.complete();
          }
          return null;
        default:
          throw MissingPluginException(
            'Unsupported Stripe Connect method: ${call.method}',
          );
      }
    });

    try {
      await _channel.invokeMethod<void>('startOnboarding', {
        'publishableKey': publishableKey,
      });
      await onboardingFinished.future;
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }
}
