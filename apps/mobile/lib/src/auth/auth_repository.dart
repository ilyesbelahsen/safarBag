import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import '../core/token_store.dart';
import 'user_profile.dart';

abstract interface class AuthRepository {
  Future<void> requestRegistrationCode(String email);
  Future<String> verifyRegistrationCode(String email, String code);
  Future<UserProfile> register({
    required String email,
    required String verificationToken,
    required String firstName,
    required String lastName,
    required String birthDate,
    required String salutation,
    required String password,
    required String phone,
  });
  Future<UserProfile> signIn(String email, String password);
  Future<void> requestPasswordReset(String email);
  Future<void> resetPassword(String email, String code, String password);
  Future<UserProfile> currentProfile();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client, this._tokenStore);

  final ApiClient _client;
  final TokenStore _tokenStore;

  @override
  Future<void> requestRegistrationCode(String email) async {
    try {
      await _client.dio.post<dynamic>(
        'auth/register/email-code/request',
        data: {'email': email.trim().toLowerCase()},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<String> verifyRegistrationCode(String email, String code) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'auth/register/email-code/verify',
        data: {'email': email.trim().toLowerCase(), 'code': code.trim()},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> ||
          body['verificationToken'] is! String) {
        throw const FormatException('The server returned an invalid response.');
      }
      return body['verificationToken'] as String;
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> register({
    required String email,
    required String verificationToken,
    required String firstName,
    required String lastName,
    required String birthDate,
    required String salutation,
    required String password,
    required String phone,
  }) => _authenticate('auth/register', {
    'email': email.trim().toLowerCase(),
    'verificationToken': verificationToken,
    'firstName': firstName.trim(),
    'lastName': lastName.trim(),
    'birthDate': birthDate,
    'salutation': salutation,
    'password': password,
    'phone': phone.trim(),
  });

  @override
  Future<UserProfile> signIn(String email, String password) => _authenticate(
    'auth/password/login',
    {'email': email.trim().toLowerCase(), 'password': password},
  );

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await _client.dio.post<dynamic>(
        'auth/password/reset/request',
        data: {'email': email.trim().toLowerCase()},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> resetPassword(String email, String code, String password) async {
    try {
      await _client.dio.post<dynamic>(
        'auth/password/reset',
        data: {
          'email': email.trim().toLowerCase(),
          'code': code.trim(),
          'password': password,
        },
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  Future<UserProfile> _authenticate(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client.dio.post<dynamic>(path, data: data);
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
