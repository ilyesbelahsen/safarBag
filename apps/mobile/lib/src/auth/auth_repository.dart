import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import '../core/token_store.dart';
import 'user_profile.dart';

abstract interface class AuthRepository {
  Future<void> requestCode(String email);
  Future<UserProfile> signIn(String email, String code);
  Future<UserProfile> currentProfile();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client, this._tokenStore);

  final ApiClient _client;
  final TokenStore _tokenStore;

  @override
  Future<void> requestCode(String email) async {
    try {
      await _client.dio.post<dynamic>(
        'auth/otp/request',
        data: {'email': email.trim().toLowerCase()},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> signIn(String email, String code) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'auth/otp/verify',
        data: {'email': email.trim().toLowerCase(), 'code': code.trim()},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid response.');
      }
      await _tokenStore.save(AuthTokens.fromJson(body));
      return await currentProfile();
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> currentProfile() async {
    try {
      final response = await _client.dio.get<dynamic>('me');
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid profile.');
      }
      return UserProfile.fromJson(body);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStoreProvider),
  ),
);
