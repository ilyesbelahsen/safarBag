import 'package:dio/dio.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.statusCode, {this.dioType, this.responseMessage});

  final int? statusCode;
  final DioExceptionType? dioType;
  final String? responseMessage;

  factory ApiFailure.fromDio(DioException error) {
    final statusCode = error.response?.statusCode;
    final message = statusCode != null && statusCode < 500
        ? _safeResponseMessage(error.response?.data)
        : null;
    return ApiFailure(
      statusCode,
      dioType: error.type,
      responseMessage: message,
    );
  }
}

String? _safeResponseMessage(Object? data) {
  if (data is! Map) return null;
  final message = data['message'];
  final messages = switch (message) {
    String value => [value],
    List values => values.whereType<String>().toList(growable: false),
    _ => const <String>[],
  };
  final safeMessages = messages
      .map((value) => value.replaceAll(RegExp(r'[\r\n]+'), ' ').trim())
      .where((value) => value.isNotEmpty)
      .map((value) => value.length > 200 ? value.substring(0, 200) : value)
      .take(5)
      .toList(growable: false);
  return safeMessages.isEmpty ? null : safeMessages.join('; ');
}

/// Use when failed requests have an explicit retry action in the UI.
Duration? noAutomaticApiRetry(int retryCount, Object error) => null;
