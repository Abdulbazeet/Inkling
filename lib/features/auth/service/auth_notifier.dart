import 'package:inkling/features/auth/service/auth_repository.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthNotifier extends AsyncNotifier<String?> {
  late final AuthRepository _authRepository;
  @override
  Future<String?> build() async {
    _authRepository = ref.read(authRepositoryProvider);
    return null;
  }

  Future<void> signUp({required String email, required String password}) async {
    state = AsyncLoading();
    try {
      final result = await _authRepository.signUp(
        email: email,
        password: password,
      );
      state = AsyncData(result);
    } catch (e, str) {
      print(e);
      state = AsyncError(e, str);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    state = AsyncLoading();
    try {
      final result = await _authRepository.signIn(
        email: email,
        password: password,
      );
      state = AsyncData(result);
    } catch (e, str) {
      print(e);
      state = AsyncError(e, str);
    }
  }

  Future<void> signOut() async {
    state = AsyncLoading();
    try {
      await _authRepository.signOut();
      state = const AsyncData(null);
    } catch (e, str) {
      print(e);
      state = AsyncError(e, str);
    }
  }

  Future<UserPreference?> getUserPreference() async {
    final result = await _authRepository.getPreference();
    return result;
  }

  Future<String> updateUserPreference({
    required Map<String, dynamic> changes,
  }) async {
    final result = await _authRepository.updatePreference(changes: changes);
    return result;
  }

  Future<String> createUserPreference({
    required Map<String, dynamic> changes,
  }) async {
    final result = await _authRepository.createPreference(changes: changes);
    return result;
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, String?>(
  AuthNotifier.new,
);
