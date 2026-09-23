import 'package:chronoshifts/features/auth/data/auth_identity_cache.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists only local identity metadata and restores it', () async {
    final cache = SharedPreferencesAuthIdentityCache();
    const user = AppAuthUser(
      id: 'user-a',
      email: 'a@example.com',
      displayName: 'A',
      avatarUrl: 'https://example.com/a.png',
    );

    await cache.write(user);

    final restored = await cache.read();
    expect(restored?.id, user.id);
    expect(restored?.email, user.email);
    expect(restored?.displayName, user.displayName);
    expect(restored?.avatarUrl, user.avatarUrl);

    final keys = (await SharedPreferences.getInstance()).getKeys();
    expect(keys, hasLength(4));
    expect(keys.any((key) => key.contains('token')), isFalse);
    expect(keys.any((key) => key.contains('session')), isFalse);
  });

  test(
    'clear removes cached identity without touching unrelated settings',
    () async {
      SharedPreferences.setMockInitialValues({
        'settings.theme_preference': 'dark',
      });
      final cache = SharedPreferencesAuthIdentityCache();
      await cache.write(
        const AppAuthUser(id: 'user-a', email: 'a@example.com'),
      );

      await cache.clear();

      expect(await cache.read(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('settings.theme_preference'), 'dark');
    },
  );
}
