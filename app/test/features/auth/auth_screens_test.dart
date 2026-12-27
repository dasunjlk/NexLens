import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/auth/presentation/auth_screens.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';

class PendingAuthRepository implements AuthRepository {
  Completer<AuthSession> completer = Completer<AuthSession>();

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) => completer.future;

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
  }) => completer.future;

  @override
  Future<AuthSession> refreshSession(String refreshToken) async =>
      AuthSession(accessToken: 'refreshed', refreshToken: refreshToken);

  @override
  Future<void> signOut(String? accessToken) async {}

  @override
  Future<void> resetPassword({required String email}) async {
    resetEmails.add(email);
  }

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

  final List<String> resetEmails = <String>[];
}

Future<void> pumpAuth(WidgetTester tester, PendingAuthRepository repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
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

void main() {
  testWidgets('validates, switches, handles errors, and submits', (
    tester,
  ) async {
    final repo = PendingAuthRepository();
    await pumpAuth(tester, repo);

    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in instead'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'person@example.com',
    );
    await tester.enterText(find.byKey(const Key('auth-password')), 'password1');
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(find.byKey(const Key('auth-loading-indicator')), findsOneWidget);

    repo.completer.completeError(const AuthException('Unable to sign in.'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to sign in.'), findsOneWidget);

    repo.completer = Completer<AuthSession>();
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    repo.completer.complete(
      const AuthSession(
        accessToken: 'token',
        refreshToken: 'refresh',
        email: 'person@example.com',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CaptureScreen), findsOneWidget);
  });

  testWidgets(
    'enforces password rules on register and supports forgot password',
    (tester) async {
      final repo = PendingAuthRepository();
      await pumpAuth(tester, repo);

      await tester.tap(find.byKey(const Key('auth-forgot-password')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('forgot-password-email')),
        'reset@example.com',
      );
      await tester.tap(find.byKey(const Key('forgot-password-submit')));
      await tester.pumpAndSettle();
      expect(repo.resetEmails, ['reset@example.com']);
      expect(
        find.text('Password reset link sent to reset@example.com.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('auth-email')),
        'person@example.com',
      );
      await tester.enterText(find.byKey(const Key('auth-password')), 'weak');
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pump();
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('auth-password')),
        'StrongPass1',
      );
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pump();
      repo.completer.complete(
        const AuthSession(
          accessToken: 'token',
          refreshToken: 'refresh',
          email: 'person@example.com',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CaptureScreen), findsOneWidget);
    },
  );

  testWidgets(
    'enforces password rules on register and supports forgot password',
    (tester) async {
      final repo = PendingAuthRepository();
      await pumpAuth(tester, repo);

      await tester.tap(find.byKey(const Key('auth-forgot-password')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('forgot-password-email')),
        'reset@example.com',
      );
      await tester.tap(find.byKey(const Key('forgot-password-submit')));
      await tester.pumpAndSettle();
      expect(repo.resetEmails, ['reset@example.com']);
      expect(
        find.text('Password reset link sent to reset@example.com.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('auth-email')),
        'person@example.com',
      );
      await tester.enterText(find.byKey(const Key('auth-password')), 'weak');
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pump();
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('auth-password')),
        'StrongPass1',
      );
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pump();
      repo.completer.complete(
        const AuthSession(
          accessToken: 'token',
          refreshToken: 'refresh',
          email: 'person@example.com',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CaptureScreen), findsOneWidget);
    },
  );
}
