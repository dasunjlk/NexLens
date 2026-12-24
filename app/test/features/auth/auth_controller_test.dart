import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/data/local/app_database.dart';
import 'package:nexlens/data/local/database_provider.dart';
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

  test('refreshAndGetAccessToken returns null when refresh fails', () async {
    final sessionStorage = SecureSessionStorage(
      storage: InMemorySecureStorage(),
    );
    await sessionStorage.write(
      const AuthSession(
        accessToken: 'acc-expired',
        refreshToken: 'ref-1',
        email: 'person@example.com',
      ),
    );

    var calls = 0;
    final repo = SupabaseAuthRepository(
      httpClient: MockClient((_) async {
        calls += 1;
        if (calls == 1) {
          return http.Response(
            jsonEncode({
              'access_token': 'acc-expired',
              'refresh_token': 'ref-2',
              'user': {'email': 'person@example.com'},
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'msg': 'Invalid grant'}), 401);
      }),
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
    expect(await controller.refreshAndGetAccessToken(), isNull);
  });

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

      final socketRepo = SupabaseAuthRepository(
        httpClient: MockClient(
          (_) async => throw const SocketException('No route to host'),
        ),
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );
      final restoredSocket = await socketRepo.restoreSession();
      expect(restoredSocket?.accessToken, 'acc-saved');

      final repo500 = SupabaseAuthRepository(
        httpClient: MockClient(
          (_) async => http.Response('Internal Server Error', 500),
        ),
        sessionStorage: sessionStorage,
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );
      final restoredOn500 = await repo500.restoreSession();
      expect(restoredOn500?.accessToken, 'acc-saved');
    },
  );

  test('invalid JSON responses throw clean AuthException', () async {
    final sessionStorage = SecureSessionStorage(
      storage: InMemorySecureStorage(),
    );

    final badGatewayRepo = SupabaseAuthRepository(
      httpClient: MockClient(
        (_) async => http.Response('<html>Bad Gateway</html>', 502),
      ),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );
    await expectLater(
      badGatewayRepo.signIn(email: 'a@b.com', password: 'secret'),
      throwsA(
        isA<AuthException>()
            .having((e) => e.message, 'message', 'Unable to sign in.')
            .having((e) => e.statusCode, 'statusCode', 502),
      ),
    );

    final invalid200Repo = SupabaseAuthRepository(
      httpClient: MockClient((_) async => http.Response('not-json', 200)),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );
    await expectLater(
      invalid200Repo.signIn(email: 'a@b.com', password: 'secret'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          'Unable to sign in.',
        ),
      ),
    );
  });

  test('restoreSession ignores stale completion after concurrent login or disposal', () async {
    final restoreCompleter = Completer<http.Response>();
    final sessionStorage = SecureSessionStorage(
      storage: InMemorySecureStorage(),
    );
    await sessionStorage.write(
      const AuthSession(
        accessToken: 'acc-old',
        refreshToken: 'ref-old',
        email: 'old@example.com',
      ),
    );

    final repo = SupabaseAuthRepository(
      httpClient: MockClient((request) {
        if (request.url.queryParameters['grant_type'] == 'refresh_token') {
          return restoreCompleter.future;
        }
        return Future.value(
          http.Response(
            jsonEncode({
              'access_token': 'acc-new',
              'refresh_token': 'ref-new',
              'user': {'email': 'new@example.com'},
            }),
            200,
          ),
        );
      }),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );

    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    final controller = container.read(authProvider.notifier);

    await controller.authenticate('new@example.com', 'secret123');
    expect(container.read(authProvider).session?.accessToken, 'acc-new');

    restoreCompleter.complete(
      http.Response(
        jsonEncode({
          'access_token': 'acc-stale',
          'refresh_token': 'ref-stale',
          'user': {'email': 'old@example.com'},
        }),
        200,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authProvider).session?.accessToken, 'acc-new');

    // Also verify disposal during in-flight restoreSession does not throw.
    final disposeCompleter = Completer<http.Response>();
    final repo2 = SupabaseAuthRepository(
      httpClient: MockClient((_) => disposeCompleter.future),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );
    final container2 = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo2)],
    );
    container2.read(authProvider);
    container2.dispose();
    disposeCompleter.complete(
      http.Response(
        jsonEncode({'access_token': 'acc-late', 'refresh_token': 'ref-late'}),
        200,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    container.dispose();
  });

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

  test('validatePasswordStrength enforces length, case, and digit rules', () {
    expect(validatePasswordStrength(''), 'Enter a password.');
    expect(
      validatePasswordStrength('Abc123'),
      'Password must be at least 8 characters.',
    );
    expect(
      validatePasswordStrength('ALLUPPER123'),
      'Password must include a lowercase letter.',
    );
    expect(
      validatePasswordStrength('alllower123'),
      'Password must include an uppercase letter.',
    );
    expect(
      validatePasswordStrength('NoDigitsHere'),
      'Password must include a number.',
    );
    expect(validatePasswordStrength('ValidPass1'), isNull);
  });

  test(
    'locks out after N consecutive sign-in failures and resets after cooldown',
    () async {
      var now = DateTime.utc(2026, 12, 24, 12, 0, 0);
      var signInCalls = 0;
      final repo = SupabaseAuthRepository(
        httpClient: MockClient((_) async {
          signInCalls += 1;
          return http.Response(jsonEncode({'msg': 'Invalid credentials'}), 401);
        }),
        sessionStorage: SecureSessionStorage(storage: InMemorySecureStorage()),
        supabaseUrl: 'https://example.supabase.co',
        anonKey: 'anon-key',
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          authConfigProvider.overrideWithValue(
            AuthConfig(
              maxFailedAttempts: 3,
              lockoutDuration: const Duration(seconds: 30),
              now: () => now,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(authProvider.notifier);
      await controller.authenticate('person@example.com', 'bad1');
      await controller.authenticate('person@example.com', 'bad2');
      expect(container.read(authProvider).isLockedOut, isFalse);

      await controller.authenticate('person@example.com', 'bad3');
      final lockedState = container.read(authProvider);
      expect(lockedState.isLockedOut, isTrue);
      expect(lockedState.lockoutSecondsRemaining, 30);
      expect(signInCalls, 3);

      // Subsequent attempt during lockout must not hit the repository.
      await controller.authenticate('person@example.com', 'bad4');
      expect(signInCalls, 3);

      // Advance clock past lockout window.
      now = now.add(const Duration(seconds: 31));
      await controller.authenticate('person@example.com', 'bad5');
      expect(signInCalls, 4);
    },
  );

  test('triggers lockout immediately on HTTP 429 rate limit', () async {
    final now = DateTime.utc(2026, 12, 24, 12, 0, 0);
    final repo = SupabaseAuthRepository(
      httpClient: MockClient(
        (_) async =>
            http.Response(jsonEncode({'msg': 'Too many requests'}), 429),
      ),
      sessionStorage: SecureSessionStorage(storage: InMemorySecureStorage()),
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        authConfigProvider.overrideWithValue(
          AuthConfig(
            maxFailedAttempts: 5,
            lockoutDuration: const Duration(seconds: 45),
            now: () => now,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(authProvider.notifier);
    await controller.authenticate('person@example.com', 'secret123');
    final state = container.read(authProvider);
    expect(state.isLockedOut, isTrue);
    expect(state.lockoutSecondsRemaining, 45);
    expect(state.errorMessage, 'Too many requests');
  });

  test('requestPasswordReset, updateCredentials, and deleteAccount clean up cloud and local data', () async {
    final calls = <String>[];
    final sessionStorage = SecureSessionStorage(
      storage: InMemorySecureStorage(),
    );
    final repo = SupabaseAuthRepository(
      httpClient: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path.endsWith('/recover')) {
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/user') && request.method == 'PUT') {
          return http.Response(
            jsonEncode({'email': 'updated@example.com'}),
            200,
          );
        }
        if (request.url.path.endsWith('/rpc/delete_own_account')) {
          return http.Response('', 204);
        }
        return http.Response(
          jsonEncode({
            'access_token': 'acc-1',
            'refresh_token': 'ref-1',
            'user': {'email': 'person@example.com'},
          }),
          200,
        );
      }),
      sessionStorage: sessionStorage,
      supabaseUrl: 'https://example.supabase.co',
      anonKey: 'anon-key',
    );

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final tempDir = await Directory.systemTemp.createTemp('nexlens_del_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });
    final imageFile = File('${tempDir.path}/capture.jpg');
    await imageFile.writeAsBytes(const [1, 2, 3]);

    final captureId = await db.insertCapture(
      CapturesCompanion.insert(
        userId: 'person@example.com',
        imagePath: imageFile.path,
      ),
    );
    await db.insertResult(
      RecognitionResultsCompanion.insert(
        captureId: captureId,
        domain: 'text',
        confidence: 0.9,
        payloadJson: '{}',
      ),
    );

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        appDatabaseProvider.overrideWith((ref) async => db),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(authProvider.notifier);
    expect(await controller.requestPasswordReset('person@example.com'), isTrue);
    expect(
      container.read(authProvider).infoMessage,
      'Password reset link sent to person@example.com.',
    );

    await controller.authenticate('person@example.com', 'StrongPass1');
    expect(
      await controller.updateCredentials(
        email: 'updated@example.com',
        password: 'Aaa11111',
      ),
      isTrue,
    );
    expect(container.read(authProvider).session?.email, 'updated@example.com');

    // Re-insert capture under updated email so deleteAccount cleans it up.
    await db.insertCapture(
      CapturesCompanion.insert(
        userId: 'updated@example.com',
        imagePath: imageFile.path,
      ),
    );

    expect(await controller.deleteAccount(), isTrue);
    expect(container.read(authProvider).status, AuthStatus.signedOut);
    expect(await sessionStorage.read(), isNull);
    expect(await db.getAllCaptures(), hasLength(1)); // only old email remained
    expect(await imageFile.exists(), isFalse);
    expect(calls, contains('POST /auth/v1/recover'));
    expect(calls, contains('PUT /auth/v1/user'));
    expect(calls, contains('POST /rest/v1/rpc/delete_own_account'));
  });
}
