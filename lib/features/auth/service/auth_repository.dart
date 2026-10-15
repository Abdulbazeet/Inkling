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
    final response = await authorizedRequest<Map<String, dynamic>>(
      request: (accessToken) {
        return dio.put<Map<String, dynamic>>(
          '/api/v1/preferences',
          data: preference.toMap(),
          options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
        );
      },
    );

    final result = UserPreference.fromMap(response.data!);

    await _cacheRepository.save(CacheKeys.userPreference, result.toJson());

    return result;
  }

  Future<UserPreference> createPreference({
    required UserPreference preference,
  }) async {
    final response = await authorizedRequest<Map<String, dynamic>>(
      request: (accessToken) {
        return dio.post<Map<String, dynamic>>(
          '/api/v1/preferences',
          data: preference.toMap(),
          options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
        );
      },
    );

    final result = UserPreference.fromMap(response.data!);

    await _cacheRepository.save(CacheKeys.userPreference, result.toJson());

    return result;
  }

  Future<UserPreference?> getPreference() async {
    try {
      final response = await authorizedRequest<Map<String, dynamic>>(
        request: (accessToken) {
          return dio.get<Map<String, dynamic>>(
            '/api/v1/preferences',
            options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
          );
        },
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

      rethrow;
    }
  }

  Future<bool> refreshSession() async {
    final refreshToken = await _cacheRepository.get(CacheKeys.refreshToken);

    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: 'http://10.0.2.2:8080',
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      final response = await refreshDio.post<Map<String, dynamic>>(
        '/api/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      final data = response.data!;

      final newAccessToken = data[CacheKeys.accessToken] as String;
      final newRefreshToken = data[CacheKeys.refreshToken] as String;

      await _cacheRepository.save(CacheKeys.accessToken, newAccessToken);

      await _cacheRepository.save(CacheKeys.refreshToken, newRefreshToken);

      return true;
    } on DioException {
      await _clearSession();
      return false;
    }
  }

  Future<void> _clearSession() async {
    await _cacheRepository.remove(CacheKeys.accessToken);
    await _cacheRepository.remove(CacheKeys.refreshToken);
    await _cacheRepository.remove(CacheKeys.userData);
    await _cacheRepository.remove(CacheKeys.userPreference);
  }

  Future<Response<T>> authorizedRequest<T>({
    required Future<Response<T>> Function(String accessToken) request,
  }) async {
    var accessToken = await _cacheRepository.get(CacheKeys.accessToken);

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('You are not signed in');
    }

    try {
      return await request(accessToken);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        rethrow;
      }

      final refreshed = await refreshSession();

      if (!refreshed) {
        rethrow;
      }

      accessToken = await _cacheRepository.get(CacheKeys.accessToken);

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Your session has expired');
      }

      return request(accessToken);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);
  return AuthRepository(cacheRepository: cacheRepository);
});
