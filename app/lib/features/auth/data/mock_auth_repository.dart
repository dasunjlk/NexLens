class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class MockAuthRepository {
  const MockAuthRepository();

  Future<void> authenticate() =>
      Future<void>.delayed(const Duration(milliseconds: 300));
}
