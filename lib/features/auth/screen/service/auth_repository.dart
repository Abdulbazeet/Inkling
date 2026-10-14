import 'package:book/config/common/cache_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  Dio dio = Dio(
    BaseOptions(
      baseUrl: 'http://10.0.2.2:8080',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await dio.post(
        '/api/v1/auth/register',
        data: {'email': email, 'password': password},
      );
      return response.data["email"] as String;
    } on DioException catch (error) {
      final message = error.response?.data?.toString() ?? 'Sign up failed';
      throw Exception(message);
    }
  }

  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final cacheRepository = CacheRepository(preferences);

      final response = await dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      );

      final data = response.data!;

      final accessToken = data['access_token'] as String;
      final refreshToken = data['refresh_token'] as String;
      final userData = data as String;

      await cacheRepository.save('access_token', accessToken);
      await cacheRepository.save('refresh_token', refreshToken);
      await cacheRepository.save('user_data', userData);

      return accessToken;
    } on DioException catch (error) {
      final message = error.response?.data?.toString() ?? 'Sign in failed';
      throw Exception(message);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});
