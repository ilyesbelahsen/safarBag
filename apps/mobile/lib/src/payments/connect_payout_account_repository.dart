import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import 'connect_payout_account.dart';

abstract interface class ConnectPayoutAccountRepository {
  Future<ConnectPayoutAccount> getStatus();
  Future<ConnectPayoutAccount> createAccount(String country);
  Future<String> createOnboardingSession();
}

class ApiConnectPayoutAccountRepository
    implements ConnectPayoutAccountRepository {
  ApiConnectPayoutAccountRepository(this._client);

  final ApiClient _client;

  @override
  Future<ConnectPayoutAccount> getStatus() async {
    try {
      final response = await _client.dio.get<dynamic>('me/stripe-account');
      return _parse(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<ConnectPayoutAccount> createAccount(String country) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'me/stripe-account',
        data: {'country': country},
      );
      return _parse(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<String> createOnboardingSession() async {
    try {
      final response = await _client.dio.post<dynamic>(
        'me/stripe-account/onboarding-session',
      );
      final data = response.data;
      if (data is! Map<String, dynamic> ||
          data['clientSecret'] is! String ||
          (data['clientSecret'] as String).isEmpty) {
        throw const FormatException(
          'The server returned an invalid onboarding session.',
        );
      }
      return data['clientSecret'] as String;
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  ConnectPayoutAccount _parse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'The server returned an invalid payout account.',
      );
    }
    return ConnectPayoutAccount.fromJson(data);
  }
}

final connectPayoutAccountRepositoryProvider =
    Provider<ConnectPayoutAccountRepository>(
      (ref) => ApiConnectPayoutAccountRepository(ref.watch(apiClientProvider)),
    );

final connectPayoutAccountStatusProvider =
    FutureProvider.autoDispose<ConnectPayoutAccount>(
      (ref) => ref.watch(connectPayoutAccountRepositoryProvider).getStatus(),
    );
