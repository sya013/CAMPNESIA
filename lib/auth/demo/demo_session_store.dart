import 'package:shared_preferences/shared_preferences.dart';

abstract interface class DemoSessionStore {
  Future<String?> read();
  Future<void> write(String session);
  Future<void> clear();
}

/// Stores ONLY a demo marker and the fixed account's nonsecret profile.
class PreferencesDemoSessionStore implements DemoSessionStore {
  PreferencesDemoSessionStore([SharedPreferencesAsync? preferences])
      : _preferences = preferences;

  static const key = 'campnesia.demo.session.v1';
  SharedPreferencesAsync? _preferences;
  SharedPreferencesAsync get preferences =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<String?> read() => preferences.getString(key);

  @override
  Future<void> write(String session) => preferences.setString(key, session);

  @override
  Future<void> clear() => preferences.remove(key);
}
