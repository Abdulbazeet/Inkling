// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:book/config/service/cache_keys.dart';
import 'package:book/models/user_prefrence.dart';
import 'package:book/models/users.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:book/config/service/cache_repository.dart';

class AuthRepository {
  final CacheRepository _cacheRepository;
  AuthRepository({required this._cacheRepository});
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
      final cacheRepository = CacheRepository();

      final response = await dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      );

      final data = response.data!;

      final accessToken = data[CacheKeys.accessToken] as String;
      final refreshToken = data[CacheKeys.refreshToken] as String;
      print('Access Token: $accessToken');
      final userData = Users.fromMap(data).toJson();
      print('error');

      await cacheRepository.save(CacheKeys.accessToken, accessToken);
      await cacheRepository.save(CacheKeys.refreshToken, refreshToken);
      await cacheRepository.save(CacheKeys.userData, userData);
      var preference = await getPreference();
      try {
        final String? dailyGoal = preference?.daily_goal;
        if (dailyGoal != null) {
          await cacheRepository.save(
            CacheKeys.userPreference,
            preference!.toJson(),
          );
        }
      } on DioException catch (error) {
        final message =
            error.response?.data?.toString() ??
            'Trouble fetching user preference';
        throw Exception(message);
      }
      return accessToken;
    } on DioException catch (error) {
      final message = error.response?.data?.toString() ?? 'Sign in failed';
      throw Exception(message);
    }
  }

  Future<UserPreference> updatePreference({
    required UserPreference preference,
  }) async {
    try {
      final token = await _cacheRepository.get(CacheKeys.accessToken);

      if (token == null || token.isEmpty) {
        throw Exception('You are not signed in');
      }

      final response = await dio.put<Map<String, dynamic>>(
        '/api/v1/preferences',
        data: preference.toMap(),
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final updatedPreference = UserPreference.fromMap(response.data!);

      await _cacheRepository.save(
        CacheKeys.userPreference,
        updatedPreference.toJson(),
      );

      return updatedPreference;
    } on DioException catch (error) {
      final message =
          error.response?.data?.toString() ?? 'Update preference failed';
      throw Exception(message);
    }
  }

  Future<UserPreference> createPreference({
    required UserPreference preference,
  }) async {
    try {
      final token = await _cacheRepository.get(CacheKeys.accessToken);

      if (token == null || token.isEmpty) {
        throw Exception('You are not signed in');
      }

      final response = await dio.post<Map<String, dynamic>>(
        '/api/v1/preferences',
        data: preference.toMap(),
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final updatedPreference = UserPreference.fromMap(response.data!);

      await _cacheRepository.save(
        CacheKeys.userPreference,
        updatedPreference.toJson(),
      );

      return updatedPreference;
    } on DioException catch (error) {
      final message =
          error.response?.data?.toString() ?? 'Create preference failed';
      throw Exception(message);
    }
  }

  Future<UserPreference?> getPreference() async {
    final token = await _cacheRepository.get(CacheKeys.accessToken);

    if (token == null || token.isEmpty) {
      throw Exception('You are not signed in');
    }

    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/api/v1/preferences',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final preference = UserPreference.fromMap(response.data!);

      await _cacheRepository.save(
        CacheKeys.userPreference,
        preference.toJson(),
      );

      return preference;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        return null;
      }

      final message =
          error.response?.data?.toString() ?? 'Get preference failed';
      throw Exception(message);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);
  return AuthRepository(cacheRepository: cacheRepository);
});
