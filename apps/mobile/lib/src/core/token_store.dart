import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw const FormatException('The server returned invalid tokens.');
    }
    return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
  }

  Map<String, String> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}

class TokenStore {
  TokenStore(this._storage);

  static const _key = 'safarbag.auth.tokens';

  final FlutterSecureStorage _storage;
  final StreamController<void> _sessionExpired =
      StreamController<void>.broadcast();
  AuthTokens? _cachedTokens;
  Future<AuthTokens?>? _readOperation;
  bool _loaded = false;

  Stream<void> get sessionExpired => _sessionExpired.stream;
  bool get hasSession => _cachedTokens != null;

  Future<AuthTokens?> read() {
    if (_loaded) return Future.value(_cachedTokens);
    return _readOperation ??= _load();
  }

  Future<void> save(AuthTokens tokens) async {
    await _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
    _cachedTokens = tokens;
    _loaded = true;
    _readOperation = null;
  }

  Future<void> clear() async {
    final hadSession = (await read()) != null;
    await _storage.delete(key: _key);
    _cachedTokens = null;
    _loaded = true;
    _readOperation = null;
    if (hadSession) _sessionExpired.add(null);
  }

  Future<AuthTokens?> _load() async {
    try {
      final encoded = await _storage.read(key: _key);
      if (encoded == null) {
        _cachedTokens = null;
      } else {
        final decoded = jsonDecode(encoded);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Stored authentication data is invalid.');
        }
        _cachedTokens = AuthTokens.fromJson(decoded);
      }
      _loaded = true;
      return _cachedTokens;
    } finally {
      _readOperation = null;
    }
  }

  Future<void> dispose() => _sessionExpired.close();
}
