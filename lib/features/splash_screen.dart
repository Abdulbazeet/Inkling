// ignore_for_file: use_build_context_synchronously

import 'package:book/config/service/cache_keys.dart';
import 'package:book/config/service/cache_repository.dart';
import 'package:book/models/user_prefrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Future<void> checkAccessToken() async {
    final cacheRepository = ref.read(cacheRepositoryProvider);
    final accessToken = await cacheRepository.get(CacheKeys.accessToken);
    final String? userPreference = await cacheRepository.get(
      CacheKeys.userPreference,
    );
    final UserPreference? preference = userPreference != null
        ? UserPreference.fromJson(userPreference)
        : null;

    final String? dailyGoal = preference?.daily_goal;

    Future.delayed(const Duration(seconds: 3), () {
      if (accessToken != null) {
        if (dailyGoal != null && dailyGoal.isNotEmpty) {
          context.go('/main-screen', extra: false);
        } else {
          context.go('/preference');
        }
        context.go('/main-screen', extra: false);
      } else {
        context.go('/onboard');
      }
    });
  }

  @override
  void initState() {
    super.initState();

    checkAccessToken();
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
