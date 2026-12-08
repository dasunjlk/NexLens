import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';

void main() {
  test('validates, authenticates, and signs out', () async {
    final container = ProviderContainer();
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

    controller.signOut();
    expect(container.read(authProvider).status, AuthStatus.signedOut);
  });
}
