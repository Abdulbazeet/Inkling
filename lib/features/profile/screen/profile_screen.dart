import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/user_preference_notifier.dart';
import 'package:inkling/features/profile/widgets/profile_widget.dart';
import 'package:inkling/models/user_prefrence.dart';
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

  Future<UserPreference> getPreference() async {
    final cache = ref.read(cacheRepositoryProvider);
    final prefs = await cache.get(CacheKeys.userPreference);

    if (prefs == null) {
      return UserPreference(
        daily_goal: "20",
        daily_reminder: true,
        reminder_time: DateTime.now(),
        isSpoilerGuard: true,
        is_premium: false,
        premium_type: null,
        created_at: DateTime.now(),
      );
    }

    final userPrefs = UserPreference.fromJson(prefs);
    return userPrefs;
  }

  int get dailyGoal =>
      int.tryParse(ref.read(userPreferenceProvider).value?.daily_goal ?? '') ??
      20;

  bool get reminderEnabled =>
      ref.read(userPreferenceProvider).value?.daily_reminder ?? true;

  bool get spoilerGuardEnabled =>
      ref.read(userPreferenceProvider).value?.isSpoilerGuard ?? true;

  TimeOfDay get reminderTime {
    final time = ref.read(userPreferenceProvider).value?.reminder_time;
    return time == null
        ? const TimeOfDay(hour: 20, minute: 0)
        : TimeOfDay.fromDateTime(time);
  }

  Future<void> showDailyGoalSheet() async {
    final presets = [10, 20, 30, 40];
    var selected = dailyGoal;
    var customMode = !presets.contains(dailyGoal);
    var customText = customMode ? dailyGoal.toString() : '';

    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily goal',
                style: context.text.titleMedium?.copyWith(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final minutes in presets)
                    ChoiceChip(
                      label: Text('$minutes min'),
                      selected: !customMode && selected == minutes,
                      onSelected: (_) => setSheetState(() {
                        customMode = false;
                        selected = minutes;
                      }),
                    ),
                  ChoiceChip(
                    label: const Text('Custom'),
                    selected: customMode,
                    onSelected: (_) => setSheetState(() => customMode = true),
                  ),
                ],
              ),
              if (customMode) ...[
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: customText,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Minutes',
                    suffixText: 'min',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => customText = value,
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final value = customMode
                        ? int.tryParse(customText)
                        : selected;
                    if (value == null || value <= 0) return;
                    Navigator.pop(sheetContext, value);
                  },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (result != null) {
      ref
          .read(userPreferenceProvider.notifier)
          .updatePreference(dailyGoal: result.toString());
    }
  }

  Future<void> showReminderTimeSheet() async {
    var picked = DateTime(2000, 1, 1, reminderTime.hour, reminderTime.minute);

    final result = await showModalBottomSheet<TimeOfDay>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SizedBox(
        height: 320,
        child: Column(
          children: [
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: picked,
                onDateTimeChanged: (value) => picked = value,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    TimeOfDay(hour: picked.hour, minute: picked.minute),
                  ),
                  child: const Text('Save'),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      ref
          .read(userPreferenceProvider.notifier)
          .updatePreference(
            reminderTime: DateTime(2000, 1, 1, result.hour, result.minute),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(userPreferenceProvider);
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
                    final email = snapshot.data?.email ?? '';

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
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: context.colors.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: context.colors.textPrimary.withValues(
                          alpha: .12,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: showDailyGoalSheet,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: .start,
                                    children: [
                                      Text(
                                        'Daily goal',
                                        style: context.text.bodyMedium
                                            ?.copyWith(
                                              color: context.colors.textPrimary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Specify how long you want to read each day',
                                        style: context.text.bodySmall?.copyWith(
                                          color: context.colors.textPrimary
                                              .withValues(alpha: .6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '$dailyGoal min',
                                  style: context.text.bodyMedium?.copyWith(
                                    color: context.colors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                          color: context.colors.textPrimary.withValues(
                            alpha: .12,
                          ),
                          thickness: 1,
                          height: 1,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            mainAxisAlignment: .spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: .start,
                                children: [
                                  Text(
                                    'Daily reminder',
                                    style: context.text.bodyMedium?.copyWith(
                                      color: context.colors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Set a daily reminder',
                                    style: context.text.bodySmall?.copyWith(
                                      color: context.colors.textPrimary
                                          .withValues(alpha: .6),
                                    ),
                                  ),
                                ],
                              ),
                              Switch(
                                value: reminderEnabled,
                                onChanged: (value) => ref
                                    .read(userPreferenceProvider.notifier)
                                    .updatePreference(dailyReminder: value),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          color: context.colors.textPrimary.withValues(
                            alpha: .12,
                          ),
                          thickness: 1,
                          height: 1,
                        ),
                        InkWell(
                          onTap: showReminderTimeSheet,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: .start,
                                  children: [
                                    Text(
                                      'Reminder time',
                                      style: context.text.bodyMedium?.copyWith(
                                        color: context.colors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Choose when you get reminded',
                                      style: context.text.bodySmall?.copyWith(
                                        color: context.colors.textPrimary
                                            .withValues(alpha: .6),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}',
                                  style: context.text.bodyMedium?.copyWith(
                                    color: context.colors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: context.colors.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: context.colors.textPrimary.withValues(
                          alpha: .12,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: .start,
                              children: [
                                Text(
                                  'Spoiler guard',
                                  style: context.text.bodyMedium?.copyWith(
                                    color: context.colors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Prevent accidental exposure of spoilers',
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.colors.textPrimary
                                        .withValues(alpha: .6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: spoilerGuardEnabled,
                           onChanged: (value) => ref
                                .read(userPreferenceProvider.notifier)
                                .updatePreference(spoilerGuard: value),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: context.colors.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: context.colors.textPrimary.withValues(
                          alpha: .12,
                        ),
                      ),
                    ),
                    child: InkWell(
                      onTap: () {},
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Text(
                          'Upgrade to premium',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
