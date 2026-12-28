import 'package:dio/dio.dart';

import 'api_config.dart';
import 'token_store.dart';

class ApiClient {
  ApiClient({required this._tokenStore, String? baseUrl})
    : _dio = Dio(
        BaseOptions(
          baseUrl: _normalizeBaseUrl(baseUrl ?? normalizedApiBaseUrl),
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      ),
      _refreshDio = Dio(
        BaseOptions(
          baseUrl: _normalizeBaseUrl(baseUrl ?? normalizedApiBaseUrl),
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (!_isPublicAuthPath(options.path)) {
            final tokens = await _tokenStore.read();
            if (tokens != null) {
              options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          if (error.response?.statusCode != 401 ||
              request.extra['authRetry'] == true ||
              _isPublicAuthPath(request.path)) {
            handler.next(error);
            return;
          }

          try {
            final tokens = await _refreshTokens();
            if (tokens == null) {
              handler.next(error);
              return;
            }
            request
              ..extra['authRetry'] = true
              ..headers['Authorization'] = 'Bearer ${tokens.accessToken}';
            handler.resolve(await _dio.fetch<dynamic>(request));
          } on DioException catch (refreshError) {
            handler.next(refreshError);
          } on FormatException catch (formatError) {
            handler.next(
              DioException(
                requestOptions: request,
                error: formatError,
                stackTrace: StackTrace.current,
              ),
            );
          }
        },
      ),
    );
  }

  final TokenStore _tokenStore;
  final Dio _dio;
  final Dio _refreshDio;
  Future<AuthTokens?>? _refreshOperation;

  Dio get dio => _dio;

  void close() {
    _dio.close(force: true);
    _refreshDio.close(force: true);
  }

  Future<AuthTokens?> _refreshTokens() {
    return _refreshOperation ??= _performRefresh().whenComplete(() {
      _refreshOperation = null;
    });
  }

  Future<AuthTokens?> _performRefresh() async {
    final previousTokens = await _tokenStore.read();
    if (previousTokens == null) return null;

    try {
      final response = await _refreshDio.post<dynamic>(
        'auth/refresh',
        data: {'refreshToken': previousTokens.refreshToken},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid response.');
      }
      final tokens = AuthTokens.fromJson(body);
      await _tokenStore.save(tokens);
      return tokens;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _tokenStore.clear();
        return null;
      }
      rethrow;
    } on FormatException {
      await _tokenStore.clear();
      rethrow;
    }
  }

  static bool _isPublicAuthPath(String path) => [
    'auth/register/email-code/request',
    'auth/register/email-code/verify',
    'auth/register',
    'auth/password/login',
    'auth/password/reset/request',
    'auth/password/reset',
    'auth/refresh',
  ].any((route) => path == route || path.endsWith('/$route'));

  static String _normalizeBaseUrl(String value) =>
      value.endsWith('/') ? value : '$value/';
}
