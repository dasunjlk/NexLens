import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async => AuthSession(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    email: email,
  );

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
  }) async => signIn(email: email, password: password);

  @override
  Future<AuthSession> refreshSession(String refreshToken) async =>
      AuthSession(accessToken: 'access-token', refreshToken: refreshToken);

  @override
  Future<void> signOut(String? accessToken) async {}

  @override
  Future<void> resetPassword({required String email}) async {}

  @override
  Future<AuthSession> updateCredentials({
    required String accessToken,
    required String refreshToken,
    String? email,
    String? password,
  }) async => AuthSession(
    accessToken: accessToken,
    refreshToken: refreshToken,
    email: email,
  );

  @override
  Future<void> deleteAccount(String accessToken) async {}
}

void main() {
  test('validates, authenticates, and signs out', () async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(authProvider.notifier);

    await controller.authenticate('bad', '');
    final invalid = container.read(authProvider);
    expect(invalid.status, AuthStatus.error);
    expect(invalid.emailError, 'Enter a valid email address.');
    expect(invalid.passwordError, 'Enter a password.');

    final request = controller.authenticate('person@example.com', 'password1');
    expect(container.read(authProvider).status, AuthStatus.loading);
    await request;
    expect(container.read(authProvider).status, AuthStatus.authenticated);

    await controller.signOut();
    expect(container.read(authProvider).status, AuthStatus.signedOut);
  });
}
