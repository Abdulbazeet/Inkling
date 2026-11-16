import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:inkling/config/service/user_preference_repository.dart';
import 'package:inkling/models/user_prefrence.dart';

class UserPreferenceNotifier extends AsyncNotifier<UserPreference> {
  @override
  Future<UserPreference> build() async {
    final local = await ref
        .read(userPreferenceRepositoryProvider)
        .getPreference();
    unawaited(sync());
    return local;
  }

  Future<void> sync() async {
    final remote = await ref
        .read(userPreferenceRepositoryProvider)
        .syncPreference();
    if (remote != null) state = AsyncData(remote);
  }

  Future<void> updatePreference({
    String? dailyGoal,
    bool? dailyReminder,
    DateTime? reminderTime,
    bool? spoilerGuard,
  }) async {
    final current = await future;

    final updated = current.copyWith(
      daily_goal: dailyGoal,
      daily_reminder: dailyReminder,
      reminder_time: reminderTime,
      isSpoilerGuard: spoilerGuard,
      updated_at: DateTime.now(),
    );

    await ref.read(userPreferenceRepositoryProvider).savePreference(updated);
    state = AsyncData(updated);
  }
}

final userPreferenceProvider =
    AsyncNotifierProvider<UserPreferenceNotifier, UserPreference>(
      UserPreferenceNotifier.new,
    );
