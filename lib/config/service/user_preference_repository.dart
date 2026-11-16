// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';

import 'package:inkling/models/user_prefrence.dart';

class UserPreferenceRepository {
  Ref ref;
  UserPreferenceRepository({required this.ref});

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

  Future<void> savePreference(UserPreference prefs) async {
    final cache = ref.read(cacheRepositoryProvider);
    await cache.save(CacheKeys.userPreference, prefs.toJson());
  }
}

final userPreferenceRepositoryProvider = Provider<UserPreferenceRepository>((
  ref,
) {
  return UserPreferenceRepository(ref: ref);
});
