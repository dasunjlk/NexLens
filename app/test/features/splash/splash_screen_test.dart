import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/core/theme/app_theme.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';
import 'package:nexlens/features/splash/presentation/splash_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.restoredSession});

  final AuthSession? restoredSession;

  @override
  Future<AuthSession?> restoreSession() async => restoredSession;

  @override
  Future<AuthSession> refreshSession(String refreshToken) =>
      throw UnimplementedError();

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) => throw UnimplementedError();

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
  }) => throw UnimplementedError();

  @override
  Future<void> deleteAccount(String accessToken) async {}
}

void main() {
  Future<void> pumpSplash(
    WidgetTester tester, {
    required Size size,
    AuthSession? restoredSession,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(restoredSession: restoredSession),
          ),
        ],
        child: MaterialApp(
          home: const SplashScreen(),
          routes: {
            '/login': (_) => const Scaffold(body: Text('Login Route')),
            '/capture': (_) => const Scaffold(body: Text('Capture Route')),
          },
        ),
      ),
    );
  }

  for (final entry in <(String, Size)>[
    ('phone portrait', const Size(400, 800)),
    ('phone landscape', const Size(800, 400)),
    ('tablet portrait', const Size(800, 1200)),
    ('tablet landscape', const Size(1200, 800)),
  ]) {
    testWidgets('SplashScreen renders branding and progress on ${entry.$1}', (
      tester,
    ) async {
      await pumpSplash(tester, size: entry.$2);

      expect(find.text('NexLens'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
      expect(find.text('Login Route'), findsOneWidget);
    });
  }

  testWidgets('SplashScreen routes to /capture when session is restored', (
    tester,
  ) async {
    await pumpSplash(
      tester,
      size: const Size(400, 800),
      restoredSession: const AuthSession(
        accessToken: 'acc-restored',
        refreshToken: 'ref-restored',
        email: 'user@example.com',
      ),
    );

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.text('Capture Route'), findsOneWidget);
    expect(find.text('Login Route'), findsNothing);
  });

  testWidgets('SplashScreen respects dark theme colorScheme', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final darkTheme = AppTheme.darkTheme;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.dark,
          home: const SplashScreen(),
          routes: {
            '/login': (_) => const Scaffold(body: Text('Login Route')),
            '/capture': (_) => const Scaffold(body: Text('Capture Route')),
          },
        ),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, darkTheme.scaffoldBackgroundColor);

    final title = tester.widget<Text>(find.text('NexLens'));
    expect(title.style?.color, darkTheme.colorScheme.onSurface);

    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.color, darkTheme.colorScheme.onSurface);
    expect(
      progress.backgroundColor,
      darkTheme.colorScheme.surfaceContainerHighest,
    );

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.text('Login Route'), findsOneWidget);
  });
}
