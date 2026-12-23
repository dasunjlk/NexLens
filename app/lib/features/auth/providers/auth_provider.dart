import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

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
  var _disposed = false;
  var _authEpoch = 0;

  @override
  AuthState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    unawaited(restoreSession());
    return const AuthState();
  }

  Future<void> restoreSession() async {
    final epoch = _authEpoch;
    final repository = ref.read(authRepositoryProvider);
    try {
      final restored = await repository.restoreSession();
      if (_disposed || epoch != _authEpoch) return;
      if (restored != null) {
        state = AuthState(status: AuthStatus.authenticated, session: restored);
      }
    } on Object {
      // Never crash app startup if session restoration fails unexpectedly.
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

    _authEpoch++;
    state = const AuthState(status: AuthStatus.loading);
    final repository = ref.read(authRepositoryProvider);
    try {
      final session = registering
          ? await repository.register(email: email, password: password)
          : await repository.signIn(email: email, password: password);
      if (_disposed) return;
      state = AuthState(status: AuthStatus.authenticated, session: session);
    } on AuthException catch (error) {
      if (_disposed) return;
      state = AuthState(status: AuthStatus.error, errorMessage: error.message);
    }
  }

  Future<void> refreshSession() async {
    final current = state.session;
    if (current == null) return;
    _authEpoch++;
    final repository = ref.read(authRepositoryProvider);
    try {
      final refreshed = await repository.refreshSession(current.refreshToken);
      if (_disposed) return;
      state = AuthState(status: AuthStatus.authenticated, session: refreshed);
    } on AuthException catch (error) {
      if (_disposed) return;
      state = AuthState(status: AuthStatus.error, errorMessage: error.message);
    }
  }

  void clearErrors() {
    if (state.status == AuthStatus.error) state = const AuthState();
  }

  Future<void> signOut() async {
    _authEpoch++;
    final token = state.session?.accessToken;
    await ref.read(authRepositoryProvider).signOut(token);
    if (_disposed) return;
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
