typedef LogoutCallback = Future<void> Function();

class AuthSessionManager {
  AuthSessionManager._();

  static final instance = AuthSessionManager._();

  LogoutCallback? logoutCallback;

  Future<void> logout() async {
    await logoutCallback?.call();
  }
}
