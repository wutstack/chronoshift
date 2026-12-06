import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// key ใน shared_preferences ว่าเคยเปิดกล่องขอสิทธิ์ของระบบแล้ว
const notificationPromptAskedKey = 'notifications.system_prompt_asked';

/// เปิดกล่องขอสิทธิ์แจ้งเตือนของระบบครั้งแรกที่เปิดแอปรุ่นนี้ครั้งเดียว
///
/// ชั่วคราวของ notification ticket 01 — ticket 04 แทนด้วยแผงขออนุญาตของแอป
/// ไม่ถามซ้ำทุกครั้งที่เปิดแอป เพราะคนที่ปฏิเสธแล้วจะเจอกล่องเดิมทุกวัน
Future<void> askNotificationPermissionOnce(
  NotificationGateway gateway, {
  Future<SharedPreferences> Function()? loadPreferences,
}) async {
  final load = loadPreferences ?? SharedPreferences.getInstance;
  final preferences = await load();
  if (preferences.getBool(notificationPromptAskedKey) ?? false) return;
  await preferences.setBool(notificationPromptAskedKey, true);
  await gateway.requestNotificationsPermission();
}
