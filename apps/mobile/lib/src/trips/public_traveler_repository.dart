import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import 'trip.dart';

abstract interface class PublicTravelerRepository {
  Future<PublicTraveler> getById(String id);
  Future<Uint8List> getPhoto(String id);
}

class ApiPublicTravelerRepository implements PublicTravelerRepository {
  ApiPublicTravelerRepository(this._client);

  final ApiClient _client;

  @override
  Future<PublicTraveler> getById(String id) async {
    try {
      final response = await _client.dio.get<dynamic>('travelers/$id');
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned an invalid public traveler.',
        );
      }
      return PublicTraveler.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Uint8List> getPhoto(String id) async {
    try {
      final response = await _client.dio.get<List<int>>(
        'travelers/$id/photo',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const FormatException(
          'The server returned an invalid public photo.',
        );
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final publicTravelerRepositoryProvider = Provider<PublicTravelerRepository>(
  (ref) => ApiPublicTravelerRepository(ref.watch(apiClientProvider)),
);

final publicTravelerProvider = FutureProvider.autoDispose
    .family<PublicTraveler, String>(
      (ref, id) => ref.watch(publicTravelerRepositoryProvider).getById(id),
    );

final publicTravelerPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List, String>(
      (ref, id) => ref.watch(publicTravelerRepositoryProvider).getPhoto(id),
    );
