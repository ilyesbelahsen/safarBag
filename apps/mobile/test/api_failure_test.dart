import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/core/api_failure.dart';

void main() {
  test('keeps short client validation messages for diagnostics', () {
    final requestOptions = RequestOptions(path: 'trips');
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': [
              'arrivalLocalAt must follow departure',
              'flightNumber is invalid',
            ],
          },
        ),
      ),
    );

    expect(
      failure.responseMessage,
      'arrivalLocalAt must follow departure; flightNumber is invalid',
    );
  });

  test('keeps a validated API error code for localized handling', () {
    final requestOptions = RequestOptions(path: 'messages');
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'code': 'MESSAGE_CONTACT_INFO_BLOCKED',
            'message': 'Phone numbers are not allowed.',
          },
        ),
      ),
    );

    expect(failure.responseCode, 'MESSAGE_CONTACT_INFO_BLOCKED');
  });

  test('does not expose arbitrary API error codes', () {
    final requestOptions = RequestOptions(path: 'messages');
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {'code': 'database password leaked'},
        ),
      ),
    );

    expect(failure.responseCode, isNull);
  });

  test('does not expose server details for internal errors', () {
    final requestOptions = RequestOptions(path: 'trips');
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 500,
          data: {'message': 'database credentials leaked'},
        ),
      ),
    );

    expect(failure.responseMessage, isNull);
    expect(failure.responseCode, isNull);
  });
}
