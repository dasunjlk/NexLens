import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_auth_repository.dart';

enum AuthStatus { signedOut, loading, authenticated, error }

class AuthState {
  const AuthState({
    this.status = AuthStatus.signedOut,
    this.emailError,
    this.passwordError,
    this.errorMessage,
  });

  final AuthStatus status;
  final String? emailError;
  final String? passwordError;
  final String? errorMessage;
}

final mockAuthRepositoryProvider = Provider<MockAuthRepository>(
  (ref) => const MockAuthRepository(),
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> authenticate(String email, String password) {
    final repository = ref.read(mockAuthRepositoryProvider);
    return _authenticate(email, password, repository.authenticate);
  }

  void clearErrors() {
    if (state.status == AuthStatus.error) state = const AuthState();
  }

  void signOut() => state = const AuthState();

  Future<void> _authenticate(
    String email,
    String password,
    Future<void> Function() action,
  ) async {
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
    try {
      await action();
      state = const AuthState(status: AuthStatus.authenticated);
    } on AuthException catch (error) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: error.message,
      );
    }
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
