import 'package:shared_preferences/shared_preferences.dart';

import 'session_store.dart';

class PrefsStore implements SessionStore {
  static const _key = 'eventsnap.session';

  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, value);
    }
  }
}
