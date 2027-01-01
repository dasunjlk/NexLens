import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';
import 'package:nexlens/features/settings/presentation/settings_screen.dart';

class _InMemoryStorage implements FlutterSecureStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AndroidOptions? aOptions,
    IOSOptions? iOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AndroidOptions? aOptions,
    IOSOptions? iOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => value == null ? _values.remove(key) : _values[key] = value;

  @override
  Future<void> delete({
    required String key,
    AndroidOptions? aOptions,
    IOSOptions? iOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _values.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SettingsFakeAuthRepo implements AuthRepository {
  bool signedOut = false;
  bool deleted = false;
  String? updatedPassword;

  @override
  Future<AuthSession?> restoreSession() async => const AuthSession(
    accessToken: 'acc-1',
    refreshToken: 'ref-1',
    email: 'user@example.com',
  );

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthSession> refreshSession(String refreshToken) =>
      throw UnimplementedError();

  @override
  Future<void> signOut(String? accessToken) async {
    signedOut = true;
  }

  @override
  Future<void> resetPassword({required String email}) async {}

  @override
  Future<AuthSession> updateCredentials({
    required String accessToken,
    required String refreshToken,
    String? email,
    String? password,
  }) async {
    updatedPassword = password;
    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      email: email ?? 'user@example.com',
    );
  }

  @override
  Future<void> deleteAccount(String accessToken) async {
    deleted = true;
  }
}

void main() {
  testWidgets(
    'settings screen updates password, toggles preferences, and deletes account',
    (tester) async {
      final repo = _SettingsFakeAuthRepo();
      final storage = _InMemoryStorage();
      final cleanedUsers = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
            preferencesStorageProvider.overrideWithValue(storage),
            localUserDataCleanerProvider.overrideWithValue((userId) async {
              cleanedUsers.add(userId);
            }),
          ],
          child: MaterialApp(
            home: const SettingsScreen(),
            routes: {
              '/login': (_) => const Scaffold(body: Text('Login Route')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('user@example.com'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-pref-save-history')));
      await tester.pumpAndSettle();
      expect(await storage.read(key: 'nexlens.pref.save_history'), 'false');

      await tester.tap(find.byKey(const Key('settings-update-password')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('settings-new-password')),
        'StrongPass1',
      );
      await tester.tap(find.byKey(const Key('settings-save-password')));
      await tester.pumpAndSettle();
      expect(repo.updatedPassword, 'StrongPass1');

      final deleteTile = find.byKey(const Key('settings-delete-account'));
      await tester.scrollUntilVisible(
        deleteTile,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(deleteTile);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-delete-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-confirm-delete')));
      await tester.pumpAndSettle();

      expect(repo.deleted, isTrue);
      expect(cleanedUsers, ['user@example.com']);
      expect(find.text('Login Route'), findsOneWidget);
    },
  );
}

