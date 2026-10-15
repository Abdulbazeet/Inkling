import 'package:book/common/app_theme.dart';
import 'package:book/config/widget/snack_bar.dart';
import 'package:book/features/auth/service/auth_notifier.dart';
import 'package:book/models/user_prefrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class Reminder extends ConsumerStatefulWidget {
  const Reminder({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ReminderState();
}

class _ReminderState extends ConsumerState<Reminder> {
  bool isLoading = false;
  bool showSnackBar = false;
  String text = '';
  bool reminderEnabled = true;
  DateTime reminderTime = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
    20,
    0,
  );
  Future<void> openTimePicker() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(reminderTime),
    );

    if (pickedTime != null) {
      setState(() {
        reminderTime = DateTime(
          reminderTime.year,
          reminderTime.month,
          reminderTime.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      });
    }
  }

  Future<void> saveReminderSettings() async {
    setState(() {
      isLoading = true;
    });

    final prefs = ref.read(authNotifierProvider.notifier);
    final preference = UserPreference(
      updated_at: DateTime.now(),
      reminder_time: reminderTime,
      daily_reminder: reminderEnabled,
    );
    try {
      await prefs.updateUserPreference(preference: preference);
      if (!mounted) return;
      context.go('/main-screen');
    } catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        showSnackBar = true;
        print('Error adding time: $e, $stackTrace');
        text = 'Error adding time: $e, $stackTrace';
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
                  child: Column(
                    crossAxisAlignment: .center,
                    mainAxisAlignment: .center,
                    children: [
                      Text(
                        'Remind me gently',
                        style: AppType.wordmark(context.colors.textPrimary),
                      ),
                      SizedBox(height: 20),
                      Text(
                        "One quiet reminder a day, only if you have not met your goal.",
                        textAlign: .center,
                      ),
                      SizedBox(height: 20),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: context.colors.surface,
                        ),
                        child: Row(
                          mainAxisAlignment: .spaceBetween,
                          children: [
                            Text(
                              'Daily reminder',
                              style: AppType.body(context.colors.textPrimary)
                                  .copyWith(fontWeight: .bold),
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
                      ),
                      SizedBox(height: 10),
                      GestureDetector(
                        onTap: () {
                          openTimePicker();
                        },
                        child: Container(
                          padding: EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            color: context.colors.surface,
                          ),
                          child: Row(
                            mainAxisAlignment: .spaceBetween,
                            children: [
                              Text(
                                TimeOfDay.fromDateTime(reminderTime)
                                    .format(context),
                                style: context.text.bodyLarge?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Icon(Icons.alarm),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  await saveReminderSettings();
                                },
                          child: isLoading
                              ? SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(),
                                )
                              : Text('Start reading'),
                        ),
                      ),
                    ],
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
