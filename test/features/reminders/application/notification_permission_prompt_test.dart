import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/reminders/application/notification_permission_prompt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingGateway extends NoopNotificationGateway {
  int requests = 0;

  @override
  Future<bool> requestNotificationsPermission() async {
    requests++;
    return true;
  }
}

void main() {
  test('ขอสิทธิ์ด้วยกล่องของระบบครั้งแรกครั้งเดียว', () async {
    SharedPreferences.setMockInitialValues({});
    final gateway = _CountingGateway();

    await askNotificationPermissionOnce(gateway);
    await askNotificationPermissionOnce(gateway);

    expect(gateway.requests, 1);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(notificationPromptAskedKey), isTrue);
  });

  test('เคยถามแล้ว (รวมจากการเปิดแอปครั้งก่อน) ไม่ถามอีก', () async {
    SharedPreferences.setMockInitialValues({notificationPromptAskedKey: true});
    final gateway = _CountingGateway();

    await askNotificationPermissionOnce(gateway);

    expect(gateway.requests, 0);
  });
}
