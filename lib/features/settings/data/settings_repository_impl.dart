import 'package:chronoshifts/features/settings/domain/repositories/settings_repository.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef SharedPreferencesLoader = Future<SharedPreferences> Function();

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({SharedPreferencesLoader? loadPreferences})
    : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  static const _themeKey = 'settings.theme_preference';
  static const _hideSubKey = 'settings.hide_sub';

  final SharedPreferencesLoader _loadPreferences;
  Future<SharedPreferences>? _preferences;

  Future<SharedPreferences> get _prefs => _preferences ??= _loadPreferences();

  @override
  Future<ThemePreference> readThemePreference() async {
    final value = (await _prefs).getString(_themeKey);
    return switch (value) {
      'light' => ThemePreference.light,
      'dark' => ThemePreference.dark,
      _ => ThemePreference.system,
    };
  }

  @override
  Future<void> saveThemePreference(ThemePreference preference) async {
    await (await _prefs).setString(_themeKey, preference.name);
  }

  @override
  Future<bool> readHideSub() async =>
      (await _prefs).getBool(_hideSubKey) ?? false;

  @override
  Future<void> saveHideSub({required bool hidden}) async {
    await (await _prefs).setBool(_hideSubKey, hidden);
  }
}
