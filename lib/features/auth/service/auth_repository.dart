// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:inkling/config/service/books_repository.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/features/reader/services/reading_repository.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:inkling/models/users.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:inkling/config/service/cache_repository.dart';

// Adjust this path to wherever books_repository.dart lives in your project.

class AuthRepository {
  final CacheRepository _cacheRepository;
  final BooksRepository _booksRepository;
  final ReadingRepository _readingRepository;
 
  AuthRepository({
    required this._cacheRepository,
    required this._booksRepository,
      required this._readingRepository,

  });

  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    try {
      FirebaseAuth auth = FirebaseAuth.instance;
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      var user = userCredential.user;
      if (user == null) {
        return Exception('User not found').toString();
      }
      FirebaseFirestore firestore = FirebaseFirestore.instance;
      Users userData = Users(
        id: user.uid,
        email: user.email,
        created_at: DateTime.now(),
      );

      await firestore.collection('users').doc(user.uid).set(userData.toMap());

      // Move any guest library into the new account. A sync failure must
      // never block sign-up.
      try {
        await _booksRepository.syncLibrary();
          await _readingRepository.syncReadingDays();

      } catch (_) {}

      return userCredential.user!.email!;
    } on FirebaseAuthException catch (error) {
      final message = error.message ?? 'Sign up failed';
      throw Exception(message);
    }
  }

  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cacheRepository = CacheRepository();

      FirebaseAuth auth = FirebaseAuth.instance;
      UserCredential userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      var user = userCredential.user;
      if (user == null) {
        return Exception('User not found').toString();
      }

      FirebaseFirestore firestore = FirebaseFirestore.instance;

      final userDoc = await firestore.collection('users').doc(user.uid).get();

      final data = userDoc.data();

      if (userDoc.exists && data != null) {
        final userData = Users.fromMap(data);

        await cacheRepository.save(CacheKeys.userData, userData.toJson());
      } else {
        final userData = Users(
          id: user.uid,
          email: user.email,
          created_at: DateTime.now(),
        );

        await firestore.collection('users').doc(user.uid).set(userData.toMap());

        await cacheRepository.save(CacheKeys.userData, userData.toJson());
      }

      // Pull the user's library from the cloud and merge any guest books.
      // A sync failure must never block sign-in.
      try {
        await _booksRepository.syncLibrary();
      } catch (_) {}

      return userCredential.user!.email!;
      // return accessToken;
    } on FirebaseAuthException catch (error) {
      final message = error.message ?? 'Sign in failed';
      throw Exception(message);
    }
  }

  Future<void> signOut() async {
    // 1. Let pending cloud writes go out, then delete EPUBs + library cache.
    await _booksRepository.clearLibrary();

    // 2. Clear everything else that is cached for this user.
    await _cacheRepository.clear();

    // 3. Sign out.
    await FirebaseAuth.instance.signOut();
  }

  Future<String> updatePreference({
    required Map<String, dynamic> changes,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('You must be signed in.');
      }

      final firestore = FirebaseFirestore.instance;
      final docRef = firestore.collection('preferences').doc(user.uid);

      // Update only the fields supplied by the screen.
      await docRef.set({
        ...changes,
        'user_id': user.uid,
      }, SetOptions(merge: true));

      // Fetch the complete, updated preference.
      final snapshot = await docRef.get();
      final data = snapshot.data();

      if (data == null) {
        return 'No data found for user preference.';
      }

      final updatedPreference = UserPreference.fromMap(data);

      await _cacheRepository.save(
        CacheKeys.userPreference,
        updatedPreference.toJson(),
      );

      return "Successfully updated user preference.";
    } on FirebaseException catch (error) {
      throw Exception(error.message ?? 'Error updating user preference');
    }
  }

  Future<String> createPreference({
    required Map<String, dynamic> changes,
  }) async {
    try {
      FirebaseAuth auth = FirebaseAuth.instance;
      var user = auth.currentUser;
      if (user == null) {
        return Exception('User not found').toString();
      }

      FirebaseFirestore firestore = FirebaseFirestore.instance;

      await firestore.collection('preferences').doc(user.uid).set({
        ...changes,
        'user_id': user.uid,
      }, SetOptions(merge: true));
      return "Successfully created user preference.";
    } on FirebaseException catch (error) {
      final message = error.message ?? 'Error creating user preference';
      throw Exception(message);
    }
  }

  Future<UserPreference?> getPreference() async {
    try {
      final cacheRepository = CacheRepository();
      FirebaseAuth auth = FirebaseAuth.instance;
      var user = auth.currentUser;
      if (user == null) {
        return null;
      }
      FirebaseFirestore firestore = FirebaseFirestore.instance;

      final userPref = await firestore
          .collection('preferences')
          .doc(user.uid)
          .get();

      final data = userPref.data();
      UserPreference? pref;

      if (userPref.exists && data != null) {
        pref = UserPreference.fromMap(data);

        await cacheRepository.save(CacheKeys.userPreference, pref.toJson());
      }

      return pref;
    } on FirebaseException catch (error) {
      final message = error.message ?? 'Error getting user preference';
      throw Exception(message);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);
  final booksRepository = ref.read(booksRepositoryProvider);
  final readingRepository = ref.read(readingRepositoryProvider);

  return AuthRepository(
    cacheRepository: cacheRepository,
    booksRepository: booksRepository,
    readingRepository: readingRepository,
  );
});
