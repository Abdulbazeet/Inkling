import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/features/profile/widgets/profile_widget.dart';
import 'package:inkling/models/users.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final Future<String> _initialFuture = character();
  late final Future<Users?> _userFuture = getUser();
  Future<String> character() async {
    final cache = ref.read(cacheRepositoryProvider);
    final user = await cache.get(CacheKeys.userData);

    if (user == null) return 'U';

    final users = Users.fromJson(user);
    final email = users.email;

    if (email == null || email.isEmpty) return 'U';

    return email[0].toUpperCase();
  }

  Future<Users?> getUser() async {
    final cache = ref.read(cacheRepositoryProvider);
    final user = await cache.get(CacheKeys.userData);

    if (user == null) return null;

    return Users.fromJson(user);
  }

  String dailyGoal = "20";
  bool reminderEnabled = true;
  bool spoilerGuardEnabled = true;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20).copyWith(top: 40),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: .center,
              children: [
                Center(
                  child: Container(
                    height: 100,
                    width: 100,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: .circle,
                      color: const Color.fromARGB(255, 218, 123, 85),
                      //  borderRadius: BorderRadius.circular(20),
                    ),
                    child: FutureBuilder<String>(
                      future: _initialFuture,
                      builder: (context, snapshot) {
                        final letter =
                            snapshot.connectionState == ConnectionState.waiting
                            ? '-'
                            : snapshot.data ?? 'U';
                        return Text(
                          letter,
                          style: AppType.wordmark(context.colors.textPrimary),
                          textAlign: TextAlign.center,
                        );
                      },
                    ),
                  ),
                ),
                SizedBox(height: 20),
                FutureBuilder<Users?>(
                  future: _userFuture,
                  builder: (context, snapshot) {
                    final user = snapshot.data;
                    //  final name = user?.name ?? 'Unknown User';
                    final email = user?.email ?? '';

                    return Text(
                      email,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
                SizedBox(height: 20),
                ProfileWidget(
                  title: 'Daily goal',
                  subtitle: 'Specify how long you want to read each day',
                  child: Text(
                    "$dailyGoal min",
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  children: [
                    Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: .start,
                          children: [
                            Text(
                              "Daily reminder",
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "Set a daily reminder ",
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.textPrimary.withValues(
                                  alpha: .6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: reminderEnabled,
                          onChanged: (value) {
                            setState(() {
                              reminderEnabled = value;
                            });
                          },
                        ),
                      ],
                    ),

                    Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: .start,
                          children: [
                            Text(
                              "Daily reminder",
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "Set a daily reminder ",
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.textPrimary.withValues(
                                  alpha: .6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          "20:00",
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 20),
                ProfileWidget(
                  title: "Spoiler guard",
                  subtitle: "Prevent accidental exposure of spoilers",
                  child: Switch(
                    value: spoilerGuardEnabled,
                    onChanged: (value) {
                      setState(() {
                        spoilerGuardEnabled = value;
                      });
                    },
                  ),
                ),
                SizedBox(height: 20),
                ProfileWidget(
                  title: "Upgrade to premium",
                  // subtitle: "",
                  // child: Switch(
                  //   value: spoilerGuardEnabled,
                  //   onChanged: (value) {
                  //     setState(() {
                  //       spoilerGuardEnabled = value;
                  //     });
                  //   },
                  // ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
