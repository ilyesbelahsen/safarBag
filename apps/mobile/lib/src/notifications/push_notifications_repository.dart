import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';

abstract interface class PushNotificationsRepository {
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String locale,
  });

  Future<void> removeDevice(String token);

  Future<Map<String, dynamic>> updatePreferences({
    required bool pushMessages,
    required bool pushBookingUpdates,
  });
}

class ApiPushNotificationsRepository implements PushNotificationsRepository {
  ApiPushNotificationsRepository(this._client);

  final ApiClient _client;

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String locale,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        'me/push-devices',
        data: {'token': token, 'platform': platform, 'locale': locale},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> removeDevice(String token) async {
    try {
      await _client.dio.delete<dynamic>(
        'me/push-devices',
        data: {'token': token},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Map<String, dynamic>> updatePreferences({
    required bool pushMessages,
    required bool pushBookingUpdates,
  }) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        'me/push-preferences',
        data: {
          'pushMessages': pushMessages,
          'pushBookingUpdates': pushBookingUpdates,
        },
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned invalid push preferences.',
        );
      }
      final preferences = response.data as Map<String, dynamic>;
      if (preferences['pushMessages'] is! bool ||
          preferences['pushBookingUpdates'] is! bool) {
        throw const FormatException(
          'The server returned invalid push preferences.',
        );
      }
      return preferences;
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final pushNotificationsRepositoryProvider =
    Provider<PushNotificationsRepository>(
      (ref) => ApiPushNotificationsRepository(ref.watch(apiClientProvider)),
    );
