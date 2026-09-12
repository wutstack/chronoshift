import 'package:chronoshifts/features/settings/data/settings_repository_impl.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'ThemeCubit ค่าเริ่มต้นตามระบบ และอ่านค่าที่บันทึกไว้ตอนเปิดแอป',
    () async {
      final first = ThemeCubit(SettingsRepositoryImpl());
      addTearDown(first.close);

      expect(first.state, ThemePreference.system);
      await first.setPreference(ThemePreference.dark);
      expect(first.state, ThemePreference.dark);

      final restored = ThemeCubit(SettingsRepositoryImpl());
      addTearDown(restored.close);
      await restored.load();

      expect(restored.state, ThemePreference.dark);
    },
  );

  test('ThemeCubit รองรับตามระบบ สว่าง และมืดครบสามค่า', () async {
    final cubit = ThemeCubit(SettingsRepositoryImpl());
    addTearDown(cubit.close);

    for (final preference in ThemePreference.values) {
      await cubit.setPreference(preference);
      expect(cubit.state, preference);

      final restored = ThemeCubit(SettingsRepositoryImpl());
      await restored.load();
      expect(restored.state, preference);
      await restored.close();
    }
  });

  test('SubVisibilityCubit จำค่าซ่อนแท็บข้ามการสร้าง cubit ใหม่', () async {
    final first = SubVisibilityCubit(SettingsRepositoryImpl());
    addTearDown(first.close);

    expect(first.state, isFalse);
    await first.setHidden(hidden: true);
    expect(first.state, isTrue);

    final restored = SubVisibilityCubit(SettingsRepositoryImpl());
    addTearDown(restored.close);
    await restored.load();

    expect(restored.state, isTrue);
  });
}
