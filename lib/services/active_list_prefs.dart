import 'package:shared_preferences/shared_preferences.dart';

/// Persists the active shopping-list [Title.title_id] so the main tab survives app restarts.
class ActiveListPrefs {
  static const _key = 'active_title_id';

  Future<void> setActiveTitleId(int? id) async {
    final p = await SharedPreferences.getInstance();
    if (id == null) {
      await p.remove(_key);
    } else {
      await p.setInt(_key, id);
    }
  }

  Future<int?> getActiveTitleId() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_key);
  }

  Future<void> clearIfMatches(int titleId) async {
    final p = await SharedPreferences.getInstance();
    if (p.getInt(_key) == titleId) {
      await p.remove(_key);
    }
  }
}
