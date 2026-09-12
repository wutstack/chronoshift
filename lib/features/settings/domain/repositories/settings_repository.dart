import 'package:chronoshifts/features/settings/domain/theme_preference.dart';

abstract interface class SettingsRepository {
  Future<ThemePreference> readThemePreference();
  Future<void> saveThemePreference(ThemePreference preference);

  Future<bool> readHideSub();
  Future<void> saveHideSub({required bool hidden});
}
