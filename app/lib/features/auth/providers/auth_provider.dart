import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

/// Returns `true` if [token] is a JWT whose `exp` claim is within [skew] of
/// (or past) the current UTC time. Non-JWT or claimless tokens return `false`.
bool isJwtExpired(String token, {Duration skew = const Duration(seconds: 30)}) {
  final parts = token.split('.');
  if (parts.length != 3) return false;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final payloadJson = utf8.decode(base64Url.decode(normalized));
    final payload = jsonDecode(payloadJson);
    if (payload is! Map<String, dynamic>) return false;
    final exp = payload['exp'];
    if (exp is! num) return false;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
    return !DateTime.now().toUtc().add(skew).isBefore(expiresAt);
  } on FormatException {
    return false;
  }
}

enum AuthStatus { signedOut, loading, authenticated, error }

class AuthState {
  const AuthState({
    this.status = AuthStatus.signedOut,
    this.session,
    this.emailError,
    this.passwordError,
    this.errorMessage,
  });

  final AuthStatus status;
  final AuthSession? session;
  final String? emailError;
  final String? passwordError;
  final String? errorMessage;
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

class AuthController extends Notifier<AuthState> {
  Future<void>? _restoreFuture;
  Future<void>? _refreshFuture;

  @override
  AuthState build() {
    unawaited(restoreSession());
    return const AuthState();
  }

  Future<void> restoreSession() {
    return _restoreFuture ??= _performRestoreSession().whenComplete(() {
      _restoreFuture = null;
    });
  }

  Future<void> _performRestoreSession() async {
    final repository = ref.read(authRepositoryProvider);
    final restored = await repository.restoreSession();
    if (restored != null) {
      state = AuthState(status: AuthStatus.authenticated, session: restored);
    }
  }

  Future<void> authenticate(
    String email,
    String password, {
    bool registering = false,
  }) async {
    final emailError = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
        ? null
        : 'Enter a valid email address.';
    final passwordError = password.isNotEmpty ? null : 'Enter a password.';
    if (emailError != null || passwordError != null) {
      state = AuthState(
        status: AuthStatus.error,
        emailError: emailError,
        passwordError: passwordError,
      );
      return;
    }

    state = const AuthState(status: AuthStatus.loading);
    final repository = ref.read(authRepositoryProvider);
    try {
      final session = registering
          ? await repository.register(email: email, password: password)
          : await repository.signIn(email: email, password: password);
      state = AuthState(status: AuthStatus.authenticated, session: session);
    } on AuthException catch (error) {
      state = AuthState(status: AuthStatus.error, errorMessage: error.message);
    }
  }

  Future<void> refreshSession() {
    return _refreshFuture ??= _performRefreshSession().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<void> _performRefreshSession() async {
    final current = state.session;
    if (current == null) return;
    final repository = ref.read(authRepositoryProvider);
    try {
      final refreshed = await repository.refreshSession(current.refreshToken);
      state = AuthState(status: AuthStatus.authenticated, session: refreshed);
    } on AuthException catch (error) {
      state = AuthState(status: AuthStatus.error, errorMessage: error.message);
    }
  }

  /// Returns a valid access token, refreshing first if the JWT is expired or
  /// within [expirySkew] of expiring.
  Future<String?> getValidAccessToken({
    Duration expirySkew = const Duration(seconds: 30),
  }) async {
    if (_restoreFuture != null) {
      await _restoreFuture;
    }
    final current = state.session;
    if (current == null) return null;
    if (isJwtExpired(current.accessToken, skew: expirySkew)) {
      await refreshSession();
      return state.session?.accessToken;
    }
    return current.accessToken;
  }

  /// Forces a single-flight session refresh and returns the new access token,
  /// or `null` if refresh fails or no session exists.
  Future<String?> refreshAndGetAccessToken() async {
    if (_restoreFuture != null) {
      await _restoreFuture;
    }
    await refreshSession();
    return state.session?.accessToken;
  }

  void clearErrors() {
    if (state.status == AuthStatus.error) state = const AuthState();
  }

  Future<void> signOut() async {
    final token = state.session?.accessToken;
    await ref.read(authRepositoryProvider).signOut(token);
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
