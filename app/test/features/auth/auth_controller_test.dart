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

  String makeJwtWithExp(int expSeconds) {
    final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
    final payload = base64Url.encode(utf8.encode('{"exp":$expSeconds}'));
    return '$header.$payload.sig';
  }

  test('isJwtExpired checks exp with skew and ignores non-JWTs', () {
    final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    expect(isJwtExpired('acc-token-1'), isFalse);
    expect(isJwtExpired(makeJwtWithExp(nowSec - 10)), isTrue);
    expect(isJwtExpired(makeJwtWithExp(nowSec + 10)), isTrue);
    expect(isJwtExpired(makeJwtWithExp(nowSec + 120)), isFalse);
  });

  test(
    'getValidAccessToken refreshes expired JWT once across concurrent calls',
    () async {
      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final expiredJwt = makeJwtWithExp(nowSec - 5);
      final freshJwt = makeJwtWithExp(nowSec + 600);

      final sessionStorage = SecureSessionStorage(
        storage: InMemorySecureStorage(),
      );
      await sessionStorage.write(
        AuthSession(
          accessToken: expiredJwt,
          refreshToken: 'ref-1',
          email: 'person@example.com',
        ),
      );

      var refreshCalls = 0;
      final client = MockClient((request) async {
        if (request.url.queryParameters['grant_type'] == 'refresh_token') {
          refreshCalls += 1;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response(
            jsonEncode({
              'access_token': refreshCalls == 1 ? expiredJwt : freshJwt,
              'refresh_token': 'ref-${refreshCalls + 1}',
              'user': {'email': 'person@example.com'},
            }),
            200,
          );
        }
        return http.Response('{}', 404);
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
      await controller.restoreSession();
      expect(refreshCalls, 1);

      // Concurrent getValidAccessToken calls on expired JWT should trigger only
      // one single-flight refresh (refreshCalls goes 1 -> 2, not 3).
      final tokens = await Future.wait([
        controller.getValidAccessToken(),
        controller.getValidAccessToken(),
      ]);
      expect(refreshCalls, 2);
      expect(tokens, [freshJwt, freshJwt]);
    },
  );
}
