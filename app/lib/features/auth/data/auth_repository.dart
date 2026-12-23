import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    this.email,
  });

  final String accessToken;
  final String refreshToken;
  final String? email;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'email': email,
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final access = json['access_token'] as String? ?? '';
    final refresh = json['refresh_token'] as String? ?? '';
    if (access.isEmpty || refresh.isEmpty) {
      throw const AuthException('Stored session is incomplete.');
    }
    return AuthSession(
      accessToken: access,
      refreshToken: refresh,
      email: json['email'] as String?,
    );
  }
}

abstract interface class AuthRepository {
  Future<AuthSession?> restoreSession();

  Future<AuthSession> signIn({required String email, required String password});

  Future<AuthSession> register({
    required String email,
    required String password,
  });

  Future<AuthSession> refreshSession(String refreshToken);

  Future<void> signOut(String? accessToken);
}

class SecureSessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _sessionKey = 'nexlens.supabase.session.v1';
  final FlutterSecureStorage _storage;

  Future<AuthSession?> read() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? AuthSession.fromJson(decoded)
          : null;
    } on Exception {
      await clear();
      return null;
    }
  }

  Future<void> write(AuthSession session) =>
      _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));

  Future<void> clear() => _storage.delete(key: _sessionKey);
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    http.Client? httpClient,
    SecureSessionStorage? sessionStorage,
    String? supabaseUrl,
    String? anonKey,
    Duration? requestTimeout,
  }) : _client = httpClient ?? http.Client(),
       _storage = sessionStorage ?? SecureSessionStorage(),
       _supabaseUrl =
           (supabaseUrl ?? const String.fromEnvironment('SUPABASE_URL'))
               .replaceAll(RegExp(r'/+$'), ''),
       _anonKey = anonKey ?? const String.fromEnvironment('SUPABASE_ANON_KEY'),
       _requestTimeout =
           requestTimeout ??
           const Duration(
             seconds: int.fromEnvironment(
               'AUTH_REQUEST_TIMEOUT_SECONDS',
               defaultValue: 15,
             ),
           );

  final http.Client _client;
  final SecureSessionStorage _storage;
  final String _supabaseUrl;
  final String _anonKey;
  final Duration _requestTimeout;

  static bool _isInvalidSessionError(int? statusCode) =>
      statusCode == 400 || statusCode == 401 || statusCode == 403;

  @override
  Future<AuthSession?> restoreSession() async {
    final stored = await _storage.read();
    if (stored == null) return null;
    if (_supabaseUrl.isEmpty || _anonKey.isEmpty) return stored;
    try {
      return await refreshSession(stored.refreshToken);
    } on AuthException catch (error) {
      if (_isInvalidSessionError(error.statusCode)) {
        await _storage.clear();
        return null;
      }
      return stored;
    } on Object {
      return stored;
    }
  }

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) => _authenticate(
    path: '/auth/v1/token?grant_type=password',
    body: <String, dynamic>{'email': email, 'password': password},
    fallbackEmail: email,
    fallbackError: 'Unable to sign in.',
  );

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
  }) => _authenticate(
    path: '/auth/v1/signup',
    body: <String, dynamic>{'email': email, 'password': password},
    fallbackEmail: email,
    fallbackError: 'Unable to register account.',
  );

  @override
  Future<AuthSession> refreshSession(String refreshToken) => _authenticate(
    path: '/auth/v1/token?grant_type=refresh_token',
    body: <String, dynamic>{'refresh_token': refreshToken},
    fallbackError: 'Session expired. Please sign in again.',
  );

  @override
  Future<void> signOut(String? accessToken) async {
    try {
      if (_supabaseUrl.isNotEmpty &&
          _anonKey.isNotEmpty &&
          (accessToken?.isNotEmpty ?? false)) {
        await _client
            .post(
              Uri.parse('$_supabaseUrl/auth/v1/logout'),
              headers: _headers(accessToken!),
            )
            .timeout(_requestTimeout);
      }
    } on Object {
      // Best-effort remote logout; always clear the local session.
    } finally {
      await _storage.clear();
    }
  }

  Future<AuthSession> _authenticate({
    required String path,
    required Map<String, dynamic> body,
    required String fallbackError,
    String? fallbackEmail,
  }) async {
    if (_supabaseUrl.isEmpty || _anonKey.isEmpty) {
      throw const AuthException('Supabase configuration is missing.');
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$_supabaseUrl$path'),
            headers: _headers(_anonKey),
            body: jsonEncode(body),
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const AuthException(
        'Authentication request timed out. Please try again.',
      );
    } on Exception {
      throw const AuthException(
        'Unable to reach authentication service. Check your connection.',
      );
    }

    var payload = const <String, dynamic>{};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      } on FormatException {
        payload = const <String, dynamic>{};
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg =
          payload['msg'] ??
          payload['error_description'] ??
          payload['message'] ??
          fallbackError;
      throw AuthException('$msg', statusCode: response.statusCode);
    }
    final user = payload['user'] as Map<String, dynamic>?;
    final accessToken = payload['access_token'] as String? ?? '';
    final refreshToken = payload['refresh_token'] as String? ?? '';
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw AuthException(fallbackError);
    }
    final session = AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      email: (user?['email'] as String?) ?? fallbackEmail,
    );
    await _storage.write(session);
    return session;
  }

  Map<String, String> _headers(String bearer) => <String, String>{
    'apikey': _anonKey,
    'Authorization': 'Bearer $bearer',
    'Content-Type': 'application/json',
  };
}
