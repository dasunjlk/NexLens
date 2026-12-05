import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/auth/data/mock_auth_repository.dart';
import 'package:nexlens/features/auth/presentation/auth_screens.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';

class PendingAuthRepository extends MockAuthRepository {
  Completer<void> completer = Completer<void>();

  @override
  Future<void> authenticate() => completer.future;
}

Future<void> pumpAuth(
  WidgetTester tester,
  PendingAuthRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [mockAuthRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: const LoginScreen(),
        routes: {
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/capture': (_) => const CaptureScreen(),
        },
      ),
    ),
  );
}

Future<void> enterCredentials(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('auth-email')),
    'person@example.com',
  );
  await tester.enterText(find.byKey(const Key('auth-password')), 'password1');
}

void main() {
  testWidgets('validates, switches, handles errors, and submits', (
    tester,
  ) async {
    final repository = PendingAuthRepository();
    await pumpAuth(tester, repository);

    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in instead'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await enterCredentials(tester);
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(find.byKey(const Key('auth-loading-indicator')), findsOneWidget);
    repository.completer.completeError(
      const AuthException('Unable to sign in.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to sign in.'), findsOneWidget);
    repository.completer = Completer<void>();
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    repository.completer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CaptureScreen), findsOneWidget);
  });
}
