import 'package:book/features/auth/screen/service/auth_repository.dart';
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
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, String?>(
  AuthNotifier.new,
);
