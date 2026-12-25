import 'package:dio/dio.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.statusCode);

  final int? statusCode;

  factory ApiFailure.fromDio(DioException error) =>
      ApiFailure(error.response?.statusCode);
}
