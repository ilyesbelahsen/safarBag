import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import '../auth/user_profile.dart';

abstract interface class ProfileRepository {
  Future<UserProfile> updateProfile({
    required String name,
    required String phone,
    required String postalAddress,
    required String description,
  });

  Future<UserProfile> updateCommunicationPreferences({
    required bool emailProductUpdates,
    required bool emailPromotions,
  });

  Future<UserProfile> requestIdentityVerification();
  Future<UserProfile> uploadPhoto(Uint8List bytes);
  Future<UserProfile> deletePhoto();
  Future<Uint8List> getPhoto();
  Future<void> closeAccount();
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._client);

  final ApiClient _client;

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String phone,
    required String postalAddress,
    required String description,
  }) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        'me',
        data: {
          'name': name,
          'phone': phone,
          'postalAddress': postalAddress,
          'description': description,
        },
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> updateCommunicationPreferences({
    required bool emailProductUpdates,
    required bool emailPromotions,
  }) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        'me/communication-preferences',
        data: {
          'emailProductUpdates': emailProductUpdates,
          'emailPromotions': emailPromotions,
        },
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> requestIdentityVerification() async {
    try {
      final response = await _client.dio.post<dynamic>(
        'me/identity-verification',
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> uploadPhoto(Uint8List bytes) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'me/photo',
        data: FormData.fromMap({
          'photo': MultipartFile.fromBytes(bytes, filename: 'profile-photo'),
        }),
      );
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<UserProfile> deletePhoto() async {
    try {
      final response = await _client.dio.delete<dynamic>('me/photo');
      return _parseProfile(response.data);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Uint8List> getPhoto() async {
    try {
      final response = await _client.dio.get<List<int>>(
        'me/photo',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const FormatException('The server returned an invalid photo.');
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> closeAccount() async {
    try {
      await _client.dio.delete<dynamic>('me');
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  UserProfile _parseProfile(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('The server returned an invalid profile.');
    }
    return UserProfile.fromJson(data);
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ApiProfileRepository(ref.watch(apiClientProvider)),
);

final profilePhotoProvider = FutureProvider.family<Uint8List, String>(
  (ref, userId) => ref.watch(profileRepositoryProvider).getPhoto(),
);
