import 'package:dio/dio.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.statusCode, {this.dioType});

  final int? statusCode;
  final DioExceptionType? dioType;

  factory ApiFailure.fromDio(DioException error) =>
      ApiFailure(error.response?.statusCode, dioType: error.type);
}

/// Use when failed requests have an explicit retry action in the UI.
Duration? noAutomaticApiRetry(int retryCount, Object error) => null;
