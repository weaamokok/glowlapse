import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the unlock on the phone, so Pro works offline and shows at
/// once on launch. The store stays the record: a restore writes it back.
abstract interface class AccessCache {
  Future<bool> read();
  Future<void> write({required bool unlocked});
}

class PreferencesAccessCache implements AccessCache {
  PreferencesAccessCache([SharedPreferencesAsync? preferences])
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const _key = 'pro_unlocked';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> read() async => await _preferences.getBool(_key) ?? false;

  @override
  Future<void> write({required bool unlocked}) =>
      _preferences.setBool(_key, unlocked);
}
