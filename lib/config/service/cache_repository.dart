import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CacheRepository {
  Future<void> save(String key, String data) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, data);
  }

  Future<String?> get(String key) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    return preferences.getString(key);
  }

  Future<void> remove(String key) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    await preferences.remove(key);
  }

  Future<void> clear() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    await preferences.clear();
  }
}

final cacheRepositoryProvider = Provider<CacheRepository>((ref) {
  return CacheRepository();
});
