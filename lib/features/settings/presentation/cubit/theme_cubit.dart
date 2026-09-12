import 'package:chronoshifts/features/settings/domain/repositories/settings_repository.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ThemeCubit extends Cubit<ThemePreference> {
  ThemeCubit(this._repository) : super(ThemePreference.system);

  final SettingsRepository _repository;

  Future<void> load() async {
    emit(await _repository.readThemePreference());
  }

  Future<void> setPreference(ThemePreference preference) async {
    emit(preference);
    await _repository.saveThemePreference(preference);
  }
}

extension ThemePreferenceMaterial on ThemePreference {
  ThemeMode get themeMode => switch (this) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };
}
