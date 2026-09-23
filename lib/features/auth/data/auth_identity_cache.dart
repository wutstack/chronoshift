import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class AuthIdentityCache {
  Future<AppAuthUser?> read();

  Future<void> write(AppAuthUser user);

  Future<void> clear();
}

class SharedPreferencesAuthIdentityCache implements AuthIdentityCache {
  SharedPreferencesAuthIdentityCache({
    Future<SharedPreferences> Function()? loadPreferences,
  }) : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  static const _idKey = 'auth.cached_user.id';
  static const _emailKey = 'auth.cached_user.email';
  static const _displayNameKey = 'auth.cached_user.display_name';
  static const _avatarUrlKey = 'auth.cached_user.avatar_url';

  final Future<SharedPreferences> Function() _loadPreferences;
  Future<SharedPreferences>? _preferences;

  Future<SharedPreferences> get _prefs => _preferences ??= _loadPreferences();

  @override
  Future<AppAuthUser?> read() async {
    final prefs = await _prefs;
    final id = prefs.getString(_idKey);
    if (id == null || id.isEmpty) return null;
    return AppAuthUser(
      id: id,
      email: prefs.getString(_emailKey) ?? '',
      displayName: prefs.getString(_displayNameKey),
      avatarUrl: prefs.getString(_avatarUrlKey),
    );
  }

  @override
  Future<void> write(AppAuthUser user) async {
    final prefs = await _prefs;
    await prefs.setString(_idKey, user.id);
    await prefs.setString(_emailKey, user.email);
    await _writeNullable(prefs, _displayNameKey, user.displayName);
    await _writeNullable(prefs, _avatarUrlKey, user.avatarUrl);
  }

  @override
  Future<void> clear() async {
    final prefs = await _prefs;
    await Future.wait([
      prefs.remove(_idKey),
      prefs.remove(_emailKey),
      prefs.remove(_displayNameKey),
      prefs.remove(_avatarUrlKey),
    ]);
  }

  Future<void> _writeNullable(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    if (value == null || value.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }
}
