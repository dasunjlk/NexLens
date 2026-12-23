import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/auth/providers/auth_provider.dart';

class InMemorySecureStorage implements FlutterSecureStorage {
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

void main() {
  test(
    'signs in, restores, refreshes, signs out, and handles errors',
    () async {
      final sessionStorage = SecureSessionStorage(
        storage: InMemorySecureStorage(),
      );
      var fail = false;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/logout')) return http.Response('', 204);
        if (fail) {
          return http.Response(jsonEncode({'msg': 'Invalid credentials'}), 401);
        }
        return http.Response(
          jsonEncode({
            'access_token': 'acc-token-1',
            'refresh_token': 'ref-token-1',
            'user': {'email': 'person@example.com'},
          }),
          200,
        );
      });

      final repo = SupabaseAuthRepository(
        httpClient: client,
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final controller = container.read(authProvider.notifier);
      await controller.authenticate('person@example.com', 'secret123');
      expect(container.read(authProvider).status, AuthStatus.authenticated);

      await controller.restoreSession();
      await controller.refreshSession();
      expect(container.read(authProvider).session?.accessToken, 'acc-token-1');

      await controller.signOut();
      expect(container.read(authProvider).status, AuthStatus.signedOut);

      fail = true;
      await controller.authenticate('person@example.com', 'wrong');
      expect(container.read(authProvider).status, AuthStatus.error);
      expect(container.read(authProvider).errorMessage, 'Invalid credentials');
    },
  );

  test(
    'restoreSession preserves valid stored session when offline or on 5xx',
    () async {
      final sessionStorage = SecureSessionStorage(
        storage: InMemorySecureStorage(),
      );
      const saved = AuthSession(
        accessToken: 'acc-saved',
        refreshToken: 'ref-saved',
        email: 'offline@example.com',
      );
      await sessionStorage.write(saved);

      final offlineRepo = SupabaseAuthRepository(
        httpClient: MockClient(
          (_) async => throw http.ClientException('Network unreachable'),
        ),
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );

      final restoredOffline = await offlineRepo.restoreSession();
      expect(restoredOffline?.accessToken, 'acc-saved');
      expect((await sessionStorage.read())?.refreshToken, 'ref-saved');

      final serverErrorRepo = SupabaseAuthRepository(
        httpClient: MockClient(
          (_) async => http.Response('Service Unavailable', 503),
        ),
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );

      final restoredOn503 = await serverErrorRepo.restoreSession();
      expect(restoredOn503?.accessToken, 'acc-saved');
      expect((await sessionStorage.read())?.refreshToken, 'ref-saved');
    },
  );

  test('restoreSession clears stored session on 401 invalid token', () async {
    final sessionStorage = SecureSessionStorage(
      storage: InMemorySecureStorage(),
    );
    await sessionStorage.write(
      const AuthSession(
        accessToken: 'acc-expired',
        refreshToken: 'ref-expired',
        email: 'expired@example.com',
      ),
    );

    final repo = SupabaseAuthRepository(
      httpClient: MockClient(
        (_) async => http.Response(jsonEncode({'msg': 'Invalid token'}), 401),
      ),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );

    expect(await repo.restoreSession(), isNull);
    expect(await sessionStorage.read(), isNull);
  });

  test(
    'auth requests time out cleanly and preserve stored session on restore',
    () async {
      final sessionStorage = SecureSessionStorage(
        storage: InMemorySecureStorage(),
      );
      await sessionStorage.write(
        const AuthSession(
          accessToken: 'acc-saved',
          refreshToken: 'ref-saved',
          email: 'slow@example.com',
        ),
      );

      final hangingClient = MockClient(
        (_) => Completer<http.Response>().future,
      );
      final repo = SupabaseAuthRepository(
        httpClient: hangingClient,
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
        requestTimeout: const Duration(milliseconds: 20),
      );

      final restored = await repo.restoreSession();
      expect(restored?.accessToken, 'acc-saved');

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final controller = container.read(authProvider.notifier);
      await controller.authenticate('slow@example.com', 'secret123');
      expect(container.read(authProvider).status, AuthStatus.error);
      expect(
        container.read(authProvider).errorMessage,
        'Authentication request timed out. Please try again.',
      );

      await repo.signOut('acc-saved');
      expect(await sessionStorage.read(), isNull);
    },
  );
}