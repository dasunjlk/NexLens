import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/local/vector_store_provider.dart';
import '../../history/data/history_repository.dart';
import '../data/auth_repository.dart';

/// Returns `true` if [token] is a JWT whose `exp` claim is within [skew] of
/// (or past) the current UTC time. Non-JWT or claimless tokens return `false`.
bool isJwtExpired(String token, {Duration skew = const Duration(seconds: 30)}) {
  final parts = token.split('.');
  if (parts.length != 3) return false;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final payloadJson = utf8.decode(base64Url.decode(normalized));
    final payload = jsonDecode(payloadJson);
    if (payload is! Map<String, dynamic>) return false;
    final exp = payload['exp'];
    if (exp is! num) return false;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
    return !DateTime.now().toUtc().add(skew).isBefore(expiresAt);
  } on FormatException {
    return false;
  }
}

/// Configuration for authentication validation and abuse protection
/// (SRS FR-01, FR-06; HLD §7.2; supabase/config.toml).
class AuthConfig {
  const AuthConfig({
    this.minPasswordLength = const int.fromEnvironment(
      'AUTH_MIN_PASSWORD_LENGTH',
      defaultValue: 8,
    ),
    this.maxFailedAttempts = const int.fromEnvironment(
      'AUTH_MAX_FAILED_ATTEMPTS',
      defaultValue: 5,
    ),
    this.lockoutDuration = const Duration(
      seconds: int.fromEnvironment('AUTH_LOCKOUT_SECONDS', defaultValue: 60),
    ),
    this.now,
  });

  final int minPasswordLength;
  final int maxFailedAttempts;
  final Duration lockoutDuration;
  final DateTime Function()? now;

  DateTime currentTime() => (now ?? () => DateTime.now().toUtc())();
}

final authConfigProvider = Provider<AuthConfig>((ref) => const AuthConfig());

typedef LocalUserDataCleaner = Future<void> Function(String userId);

final localUserDataCleanerProvider = Provider<LocalUserDataCleaner>((ref) {
  return (String userId) async {
    final db = await ref.read(appDatabaseProvider.future);
    await db.deleteAllDataForUser(userId);
    final vectorStore = await ref.read(vectorStoreProvider.future);
    await vectorStore.deleteAllForProfile(userId);
  };
});

String? validateEmailAddress(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
    ? null
    : 'Enter a valid email address.';

/// Validates password complexity against `supabase/config.toml` rules
/// (minimum length, lowercase, uppercase, and digit).
String? validatePasswordStrength(String password, {int minLength = 8}) {
  if (password.isEmpty) {
    return 'Enter a password.';
  }
  if (password.length < minLength) {
    return 'Password must be at least $minLength characters.';
  }
  if (!RegExp(r'[a-z]').hasMatch(password)) {
    return 'Password must include a lowercase letter.';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must include an uppercase letter.';
  }
  if (!RegExp(r'[0-9]').hasMatch(password)) {
    return 'Password must include a number.';
  }
  return null;
}

enum AuthStatus { signedOut, loading, authenticated, error }

class AuthState {
  const AuthState({
    this.status = AuthStatus.signedOut,
    this.session,
    this.emailError,
    this.passwordError,
    this.errorMessage,
    this.infoMessage,
    this.failedAttempts = 0,
    this.lockoutUntil,
    this.lockoutSecondsRemaining = 0,
  });

  final AuthStatus status;
  final AuthSession? session;
  final String? emailError;
  final String? passwordError;
  final String? errorMessage;
  final String? infoMessage;
  final int failedAttempts;
  final DateTime? lockoutUntil;
  final int lockoutSecondsRemaining;

  bool get isLockedOut => lockoutSecondsRemaining > 0;
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

class AuthController extends Notifier<AuthState> {
  var _disposed = false;
  var _authEpoch = 0;
  var _failedAttempts = 0;
  DateTime? _lockoutUntil;
  Timer? _lockoutTimer;
  Future<void>? _restoreFuture;
  Future<void>? _refreshFuture;

  @override
  AuthState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _lockoutTimer?.cancel();
      _lockoutTimer = null;
    });
    unawaited(restoreSession());
    return const AuthState();
  }

  Future<void> restoreSession() {
    return _restoreFuture ??= _performRestoreSession().whenComplete(() {
      _restoreFuture = null;
    });
  }

  Future<void> _performRestoreSession() async {
    final epoch = _authEpoch;
    final repository = ref.read(authRepositoryProvider);
    try {
      final restored = await repository.restoreSession();
      if (_disposed || epoch != _authEpoch) return;
      if (restored != null) {
        state = AuthState(status: AuthStatus.authenticated, session: restored);
      }
    } on Object {
      // Never crash app startup if session restoration fails unexpectedly.
    }
  }

  Future<void> authenticate(
    String email,
    String password, {
    bool registering = false,
  }) async {
    final config = ref.read(authConfigProvider);
    if (!registering) {
      final remaining = _remainingLockoutSeconds(config);
      if (remaining > 0) {
        state = AuthState(
          status: AuthStatus.error,
          errorMessage: _lockoutMessage(remaining),
          failedAttempts: _failedAttempts,
          lockoutUntil: _lockoutUntil,
          lockoutSecondsRemaining: remaining,
        );
        return;
      }
    }

    final emailError = validateEmailAddress(email);
    final passwordError = registering
        ? validatePasswordStrength(
            password,
            minLength: config.minPasswordLength,
          )
        : (password.isNotEmpty ? null : 'Enter a password.');
    if (emailError != null || passwordError != null) {
      state = AuthState(
        status: AuthStatus.error,
        emailError: emailError,
        passwordError: passwordError,
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
        lockoutSecondsRemaining: _remainingLockoutSeconds(config),
      );
      return;
    }

    _authEpoch++;
    state = AuthState(
      status: AuthStatus.loading,
      failedAttempts: _failedAttempts,
      lockoutUntil: _lockoutUntil,
      lockoutSecondsRemaining: _remainingLockoutSeconds(config),
    );
    final repository = ref.read(authRepositoryProvider);
    try {
      final session = registering
          ? await repository.register(email: email, password: password)
          : await repository.signIn(email: email, password: password);
      if (_disposed) return;
      _resetLockout();
      state = AuthState(status: AuthStatus.authenticated, session: session);
    } on AuthException catch (error) {
      if (_disposed) return;
      if (error.isRateLimited) {
        _triggerLockout(config, customMessage: error.message);
        return;
      }
      if (!registering) {
        _failedAttempts += 1;
        if (_failedAttempts >= config.maxFailedAttempts) {
          _triggerLockout(config);
          return;
        }
      }
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: error.message,
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
        lockoutSecondsRemaining: _remainingLockoutSeconds(config),
      );
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    final config = ref.read(authConfigProvider);
    final emailError = validateEmailAddress(email);
    if (emailError != null) {
      state = AuthState(
        status: AuthStatus.error,
        emailError: emailError,
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
        lockoutSecondsRemaining: _remainingLockoutSeconds(config),
      );
      return false;
    }

    state = AuthState(
      status: AuthStatus.loading,
      failedAttempts: _failedAttempts,
      lockoutUntil: _lockoutUntil,
      lockoutSecondsRemaining: _remainingLockoutSeconds(config),
    );
    try {
      await ref.read(authRepositoryProvider).resetPassword(email: email);
      if (_disposed) return false;
      state = AuthState(
        status: AuthStatus.signedOut,
        infoMessage: 'Password reset link sent to $email.',
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
        lockoutSecondsRemaining: _remainingLockoutSeconds(config),
      );
      return true;
    } on AuthException catch (error) {
      if (_disposed) return false;
      if (error.isRateLimited) {
        _triggerLockout(config, customMessage: error.message);
        return false;
      }
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: error.message,
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
        lockoutSecondsRemaining: _remainingLockoutSeconds(config),
      );
      return false;
    }
  }

  Future<bool> updateCredentials({String? email, String? password}) async {
    final current = state.session;
    if (current == null) {
      state = const AuthState(
        status: AuthStatus.error,
        errorMessage: 'You must be signed in to update credentials.',
      );
      return false;
    }
    final config = ref.read(authConfigProvider);
    final trimmedEmail = email?.trim();
    final emailError = (trimmedEmail != null && trimmedEmail.isNotEmpty)
        ? validateEmailAddress(trimmedEmail)
        : null;
    final passwordError = (password != null && password.isNotEmpty)
        ? validatePasswordStrength(
            password,
            minLength: config.minPasswordLength,
          )
        : null;
    if (emailError != null || passwordError != null) {
      state = AuthState(
        status: AuthStatus.authenticated,
        session: current,
        emailError: emailError,
        passwordError: passwordError,
      );
      return false;
    }

    final token = await getValidAccessToken() ?? current.accessToken;
    try {
      final updated = await ref
          .read(authRepositoryProvider)
          .updateCredentials(
            accessToken: token,
            refreshToken: current.refreshToken,
            email: trimmedEmail,
            password: password,
          );
      if (_disposed) return false;
      state = AuthState(
        status: AuthStatus.authenticated,
        session: updated,
        infoMessage: 'Account credentials updated.',
      );
      return true;
    } on AuthException catch (error) {
      if (_disposed) return false;
      state = AuthState(
        status: AuthStatus.authenticated,
        session: current,
        errorMessage: error.message,
      );
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    final current = state.session;
    if (current == null) return false;

    final userId = resolveLocalUserId(current);
    final token = await getValidAccessToken() ?? current.accessToken;
    try {
      await ref.read(authRepositoryProvider).deleteAccount(token);
      await ref.read(localUserDataCleanerProvider)(userId);
      if (_disposed) return false;
      _authEpoch++;
      _resetLockout();
      state = const AuthState(
        status: AuthStatus.signedOut,
        infoMessage: 'Your account and local data have been deleted.',
      );
      return true;
    } on AuthException catch (error) {
      if (_disposed) return false;
      state = AuthState(
        status: AuthStatus.authenticated,
        session: current,
        errorMessage: error.message,
      );
      return false;
    }
  }

  int _remainingLockoutSeconds(AuthConfig config) {
    final until = _lockoutUntil;
    if (until == null) return 0;
    final diffMs = until.difference(config.currentTime()).inMilliseconds;
    if (diffMs <= 0) {
      _lockoutUntil = null;
      _failedAttempts = 0;
      _lockoutTimer?.cancel();
      _lockoutTimer = null;
      return 0;
    }
    return (diffMs / 1000).ceil();
  }

  String _lockoutMessage(int seconds) =>
      'Too many failed sign-in attempts. Try again in ${seconds}s.';

  void _triggerLockout(AuthConfig config, {String? customMessage}) {
    _lockoutUntil = config.currentTime().add(config.lockoutDuration);
    final remaining = _remainingLockoutSeconds(config);
    state = AuthState(
      status: AuthStatus.error,
      errorMessage: customMessage ?? _lockoutMessage(remaining),
      failedAttempts: _failedAttempts,
      lockoutUntil: _lockoutUntil,
      lockoutSecondsRemaining: remaining,
    );
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) {
        _lockoutTimer?.cancel();
        return;
      }
      final left = _remainingLockoutSeconds(config);
      if (left <= 0) {
        _lockoutTimer?.cancel();
        _lockoutTimer = null;
        if (state.status == AuthStatus.error) {
          state = const AuthState();
        }
      } else {
        state = AuthState(
          status: AuthStatus.error,
          errorMessage: _lockoutMessage(left),
          failedAttempts: _failedAttempts,
          lockoutUntil: _lockoutUntil,
          lockoutSecondsRemaining: left,
        );
      }
    });
  }

  void _resetLockout() {
    _failedAttempts = 0;
    _lockoutUntil = null;
    _lockoutTimer?.cancel();
    _lockoutTimer = null;
  }

  Future<void> refreshSession() {
    return _refreshFuture ??= _performRefreshSession().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<void> _performRefreshSession() async {
    final current = state.session;
    if (current == null) return;
    _authEpoch++;
    final repository = ref.read(authRepositoryProvider);
    try {
      final refreshed = await repository.refreshSession(current.refreshToken);
      if (_disposed) return;
      state = AuthState(status: AuthStatus.authenticated, session: refreshed);
    } on AuthException catch (error) {
      if (_disposed) return;
      state = AuthState(status: AuthStatus.error, errorMessage: error.message);
    }
  }

  /// Returns a valid access token, refreshing first if the JWT is expired or
  /// within [expirySkew] of expiring.
  Future<String?> getValidAccessToken({
    Duration expirySkew = const Duration(seconds: 30),
  }) async {
    if (_restoreFuture != null) {
      await _restoreFuture;
    }
    final current = state.session;
    if (current == null) return null;
    if (isJwtExpired(current.accessToken, skew: expirySkew)) {
      await refreshSession();
      return state.session?.accessToken;
    }
    return current.accessToken;
  }

  /// Forces a single-flight session refresh and returns the new access token,
  /// or `null` if refresh fails or no session exists.
  Future<String?> refreshAndGetAccessToken() async {
    if (_restoreFuture != null) {
      await _restoreFuture;
    }
    if (state.session == null) return null;
    await refreshSession();
    if (state.status != AuthStatus.authenticated) return null;
    return state.session?.accessToken;
  }

  void clearErrors() {
    if (state.isLockedOut) return;
    if (state.status == AuthStatus.error ||
        state.emailError != null ||
        state.passwordError != null ||
        state.errorMessage != null ||
        state.infoMessage != null) {
      state = AuthState(
        status: state.session != null
            ? AuthStatus.authenticated
            : AuthStatus.signedOut,
        session: state.session,
        failedAttempts: _failedAttempts,
        lockoutUntil: _lockoutUntil,
      );
    }
  }

  Future<void> signOut() async {
    _authEpoch++;
    _resetLockout();
    final token = state.session?.accessToken;
    await ref.read(authRepositoryProvider).signOut(token);
    if (_disposed) return;
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
