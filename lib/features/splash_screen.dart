// ignore_for_file: use_build_context_synchronously

import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/features/auth/service/auth_notifier.dart';
import 'package:inkling/features/auth/service/auth_repository.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Future<void> routeCheck() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    FirebaseAuth auth = FirebaseAuth.instance;

    final cacheRepository = ref.read(cacheRepositoryProvider);
    var user = auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      context.go('/onboard');
      return;
    }

    try {
      final preferenceString = await cacheRepository.get(
        CacheKeys.userPreference,
      );
      UserPreference? preference = preferenceString != null
          ? UserPreference.fromJson(preferenceString)
          : null;

      if (!mounted) return;

      if (preference == null ||
          preference.daily_goal == null ||
          preference.daily_goal!.isEmpty) {
        var authNotifier = ref.watch(authNotifierProvider.notifier);
        UserPreference? pref = await authNotifier.getUserPreference();
        if (pref != null &&
            pref.daily_goal != null &&
            pref.daily_goal!.isNotEmpty) {
          context.go('/main-screen', extra: true);
          return;
        }
        context.go('/preference');
        return;
      }

      context.go('/main-screen', extra: false);
    } on DioException catch (error) {
      if (!mounted) return;

      if (error.response?.statusCode == 401) {
        await cacheRepository.remove(CacheKeys.accessToken);
        await cacheRepository.remove(CacheKeys.refreshToken);
        await cacheRepository.remove(CacheKeys.userPreference);

        if (!mounted) return;
        context.go('/onboard');
        return;
      }
    }
  }

  @override
  void initState() {
    super.initState();

    routeCheck();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          height: 100,
          width: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            image: const DecorationImage(
              image: AssetImage("assets/app-icon-1024.png"),
            ),
          ),
          //  child: Image.asset("assets/app-icon-1024.png"),
        ),
      ),
    );
  }
}
