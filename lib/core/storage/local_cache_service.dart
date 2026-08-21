import 'package:shared_preferences/shared_preferences.dart';

/// Wraps SharedPreferences for the small amount of non-sensitive local
/// state the app persists: last-loaded project/task JSON (for offline
/// viewing) and simple debug toggles.
class LocalCacheService {
  LocalCacheService(this._prefs);

  final SharedPreferences _prefs;

  static const projectsCacheKey = 'cache_projects_json';
  static const tasksCacheKeyPrefix = 'cache_tasks_json_';
  static const lastSyncedAtKey = 'cache_last_synced_at';

  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  Future<String?> readString(String key) async {
    return _prefs.getString(key);
  }

  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}
