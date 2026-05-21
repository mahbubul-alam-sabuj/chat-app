import 'package:moo_talk/src/common/network/token_provider.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final TokenNotifier tokenNotifier;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.tokenNotifier,
  });

  @override
  Future<User> login({required String email, required String password}) async {
    final response = await remoteDataSource.login(
      email: email,
      password: password,
    );
    final token =
        response['accessToken'] as String? ?? response['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await tokenNotifier.setToken(token);
    }
    final userJson = response['user'] as Map<String, dynamic>? ?? response;
    return User.fromJson(userJson);
  }

  @override
  Future<User> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await remoteDataSource.signup(
      name: name,
      email: email,
      password: password,
    );
    final token =
        response['accessToken'] as String? ?? response['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await tokenNotifier.setToken(token);
    }
    final userJson =
        response['user'] as Map<String, dynamic>? ?? response['user'];
    return User.fromJson(userJson as Map<String, dynamic>);
  }

  @override
  Future<User?> restoreSession() async {
    try {
      final userJson = await remoteDataSource.me();
      return User.fromJson(userJson);
    } catch (_) {
      await tokenNotifier.clearToken();
      return null;
    }
  }
}
