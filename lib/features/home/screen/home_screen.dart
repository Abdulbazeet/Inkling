import 'package:book/common/app_theme.dart';
import 'package:book/config/service/cache_keys.dart';
import 'package:book/config/service/cache_repository.dart';
import 'package:book/features/auth/service/auth_notifier.dart';
import 'package:book/models/users.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Future<String> character() async {
    final cache = ref.read(cacheRepositoryProvider);
    final user = await cache.get(CacheKeys.userData);

    if (user == null) return 'U';

    final users = Users.fromJson(user);
    final email = users.email;

    if (email == null || email.isEmpty) return 'U';

    return email[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                width: double.infinity,
                height: height * 0.35,
                padding: EdgeInsets.all(20).copyWith(bottom: 0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.colors.accent,

                      context.colors.accent.withValues(alpha: .7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            height: 50,
                            width: 55,
                            alignment: Alignment.center,
                            //  padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 218, 123, 85),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: SizedBox.expand(
                              child: FutureBuilder<String>(
                                future: character(),
                                builder: (context, snapshot) {
                                  final character =
                                      snapshot.connectionState ==
                                          ConnectionState.waiting
                                      ? '-'
                                      : snapshot.data ?? 'U';

                                  return Center(
                                    child: Text(
                                      character,
                                      style: AppType.wordmark(
                                        context.colors.textPrimary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            padding: EdgeInsets.all(15),
                            height: 50,
                            width: 55,
                            decoration: BoxDecoration(
                              color: Color.fromARGB(255, 218, 123, 85),

                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: SvgPicture.asset(
                              'assets/svgs/icons/bell.svg',
                              color: context.colors.bg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: height * 0.30,
              left: 0,
              right: 0,
              child: Container(
                height: double.infinity,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.colors.bg,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(30),
                    right: Radius.circular(30),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
