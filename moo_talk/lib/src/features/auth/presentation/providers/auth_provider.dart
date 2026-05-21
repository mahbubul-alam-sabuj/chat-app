import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../../../common/network/auth_session_manager.dart';
import '../../../../common/network/dio_provider.dart';
import '../../../../common/network/token_provider.dart';
import '../../../../common/database/local_database.dart';
import '../../../../common/notifications/firebase_notifications.dart';

final authRemoteDataSourceProvider = Provider((ref) {
  return AuthRemoteDataSource(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    tokenNotifier: ref.watch(tokenProvider.notifier),
  );
});

class AuthNotifier extends StateNotifier<AsyncValue<User?>> {
  AuthNotifier(this._repository, this._ref)
    : super(const AsyncValue.loading()) {
    AuthSessionManager.instance.logoutCallback = logout;
    _restoreSession();
  }

  final AuthRepository _repository;
  final Ref _ref;

  Future<void> _restoreSession() async {
    try {
      final user = await _repository.restoreSession();
      if (user != null) {
        try {
          await NotificationManager.subscribeUserChannel(user.id);
        } catch (e) {}
      }
      state = AsyncValue.data(user);
    } catch (_) {
      state = const AsyncValue.data(null);
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.login(email: email, password: password);
      try {
        await NotificationManager.subscribeUserChannel(user.id);
      } catch (e) {}
      state = AsyncValue.data(user);
    } catch (error) {
      state = const AsyncValue.data(null);

      rethrow;
    }
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signup(
        name: name,
        email: email,
        password: password,
      );
      try {
        await NotificationManager.subscribeUserChannel(user.id);
      } catch (e) {}
      state = AsyncValue.data(user);
    } catch (error) {
      state = const AsyncValue.data(null);

      rethrow;
    }
  }

  Future<void> logout() async {
    final userId = state.value?.id;
    if (userId != null) {
      try {
        await NotificationManager.unsubscribeUserChannel(userId);
      } catch (e) {}
    }
    state = const AsyncValue.data(null);
    await _ref.read(tokenProvider.notifier).clearToken();

    await LocalDatabase.clearAll();
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<User?>>((ref) {
      return AuthNotifier(ref.watch(authRepositoryProvider), ref);
    });
