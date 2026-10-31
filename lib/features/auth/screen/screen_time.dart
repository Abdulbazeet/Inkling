import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/widget/snack_bar.dart';
import 'package:inkling/features/auth/service/auth_notifier.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ScreenTime extends ConsumerStatefulWidget {
  const ScreenTime({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ScreenTimeState();
}

class _ScreenTimeState extends ConsumerState<ScreenTime> {
  int selectedIndex = 1;
  bool isLoading = false;
  bool showSnackBar = false;
  String text = '';
  List<String> dailyGoal = ["5", "10", "20", "30"];

  Future<void> addScreenTime() async {
    setState(() {
      isLoading = true;
    });
    final prefs = ref.read(authNotifierProvider.notifier);
    UserPreference preference = UserPreference();

    try {
      await prefs.updateUserPreference(
        changes: {
          'updated_at': DateTime.now().millisecondsSinceEpoch,
          'daily_goal': dailyGoal[selectedIndex],
        },
      );
      if (!mounted) return;
      context.go('/reminder');
    } catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        text = "Error adding dailygoal: $e";
        showSnackBar = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox.expand(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: .center,
                      children: [
                        Text(
                          'How much time can you give each day?',
                          textAlign: .center,
                          style: AppType.wordmark(context.colors.textPrimary),
                        ),
                        SizedBox(height: 20),
                        Text('Small is good. Consistency beats volume.'),
                        SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIndex = 0;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: selectedIndex == 0
                                        ? context.colors.accent
                                        : context.colors.accent.withValues(
                                            alpha: .2,
                                          ),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    '${dailyGoal[0]} min',
                                    textAlign: .center,
                                    style: AppType.subhead(
                                      selectedIndex == 0
                                          ? context.colors.textPrimary
                                          : context.colors.accent,
                                    ).copyWith(fontWeight: .bold),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIndex = 1;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: selectedIndex == 1
                                        ? context.colors.accent
                                        : context.colors.accent.withValues(
                                            alpha: .2,
                                          ),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    '${dailyGoal[1]} min',
                                    textAlign: .center,

                                    style: AppType.subhead(
                                      selectedIndex == 1
                                          ? context.colors.textPrimary
                                          : context.colors.accent,
                                    ).copyWith(fontWeight: .bold),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIndex = 2;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: selectedIndex == 2
                                        ? context.colors.accent
                                        : context.colors.accent.withValues(
                                            alpha: .2,
                                          ),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    '${dailyGoal[2]} min',
                                    textAlign: .center,

                                    style: AppType.subhead(
                                      selectedIndex == 2
                                          ? context.colors.textPrimary
                                          : context.colors.accent,
                                    ).copyWith(fontWeight: .bold),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),

                        ///
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  '5 min',
                                  textAlign: .center,
                                  style: AppType.subhead(Colors.transparent)
                                      .copyWith(fontWeight: .bold),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIndex = 3;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: selectedIndex == 3
                                        ? context.colors.accent
                                        : context.colors.accent.withValues(
                                            alpha: .2,
                                          ),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    '${dailyGoal[3]} min',
                                    textAlign: .center,

                                    style: AppType.subhead(
                                      selectedIndex == 3
                                          ? context.colors.textPrimary
                                          : context.colors.accent,
                                    ).copyWith(fontWeight: .bold),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  '20 min',
                                  textAlign: .center,

                                  style: AppType.subhead(Colors.transparent)
                                      .copyWith(fontWeight: .bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 40),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isLoading
                                ? null
                                : () async {
                                    await addScreenTime();
                                  },
                            child: isLoading
                                ? SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(),
                                  )
                                : Text('Continue'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (showSnackBar)
              SnackBarWidget(
                text: text,
                backgroundColor: Colors.red,
                onDismissed: () {
                  setState(() {
                    showSnackBar = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}
