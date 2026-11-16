// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    unawaited(
      FirebaseFirestore.instance
          .collection('user_preferences')
          .doc(user.uid)
          .set({...prefs.toMap(), 'user_id': user.uid})
          .catchError((_) {}),
    );
  }

  Future<UserPreference?> syncPreference() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = FirebaseFirestore.instance
        .collection('user_preferences')
        .doc(user.uid);

    try {
      final snapshot = await doc.get();
      final local = await getPreference();

      if (!snapshot.exists) {
        unawaited(
          doc.set({...local.toMap(), 'user_id': user.uid}).catchError((_) {}),
        );
        return null;
      }

      final remote = UserPreference.fromMap(snapshot.data()!);
      final localTime = local.updated_at;
      final remoteTime = remote.updated_at;

      if (remoteTime != null &&
          (localTime == null || remoteTime.isAfter(localTime))) {
        final cache = ref.read(cacheRepositoryProvider);
        await cache.save(CacheKeys.userPreference, remote.toJson());
        return remote;
      }

      if (localTime != null &&
          (remoteTime == null || localTime.isAfter(remoteTime))) {
        unawaited(
          doc.set({...local.toMap(), 'user_id': user.uid}).catchError((_) {}),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

final userPreferenceRepositoryProvider = Provider<UserPreferenceRepository>((
  ref,
) {
  return UserPreferenceRepository(ref: ref);
});
