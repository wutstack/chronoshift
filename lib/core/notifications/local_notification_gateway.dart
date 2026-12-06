import 'dart:async';
import 'dart:developer' as developer;

import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// ชื่อ drawable ของไอคอนเล็กบนแถบแจ้งเตือน ต้องเป็นรูปสีเดียวพื้นโปร่ง
/// และต้องอยู่ใน `res/raw/keep.xml` ไม่งั้น release build ตัดทิ้ง
const notificationIcon = '@drawable/ic_stat_chronoshift';

/// อ่านชื่อเขตเวลาของเครื่อง เช่น `Asia/Bangkok`
typedef LocalTimezoneReader = Future<String> Function();

Future<String> _deviceTimezone() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;

/// [NotificationGateway] บน Android ห่อ `flutter_local_notifications`
///
/// คุยกับ [AndroidFlutterLocalNotificationsPlugin] ตรง ๆ ไม่ผ่านตัวรวมทุก
/// แพลตฟอร์ม เพราะสิทธิ์ตรงเวลาและ launch details เป็นของ Android อยู่แล้ว
/// และเทสต์ใส่ตัวปลอมแทนได้ทั้งตัว
class LocalNotificationGateway implements NotificationGateway {
  LocalNotificationGateway({
    AndroidFlutterLocalNotificationsPlugin? plugin,
    LocalTimezoneReader? localTimezone,
  }) : _plugin = plugin ?? AndroidFlutterLocalNotificationsPlugin(),
       _localTimezone = localTimezone ?? _deviceTimezone;

  final AndroidFlutterLocalNotificationsPlugin _plugin;
  final LocalTimezoneReader _localTimezone;
  final _taps = StreamController<String>.broadcast();
  Future<bool>? _ready;

  @override
  Future<void> initialize() async {
    await (_ready ??= _initialize());
  }

  Future<bool> _initialize() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await _localTimezone()));
    } on Object catch (error) {
      // เวลาที่จัดคิวเป็นจุดเวลาเดียวกันไม่ว่าเขตไหน (TZDateTime.from แปลงจาก
      // instant) เขตที่อ่านไม่ได้จึงใช้ UTC แทนได้โดยแจ้งเตือนยังตรงเวลา
      _log('อ่านเขตเวลาของเครื่องไม่ได้ ใช้ UTC แทน', error);
      tz.setLocalLocation(tz.UTC);
    }
    try {
      await _plugin.initialize(
        settings: const AndroidInitializationSettings(notificationIcon),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && !_taps.isClosed) _taps.add(payload);
        },
      );
      return true;
    } on Object catch (error) {
      _log('เตรียมแจ้งเตือนไม่สำเร็จ แอปจะไม่เตือน', error);
      return false;
    }
  }

  Future<bool> _whenReady() => _ready ?? Future.value(false);

  @override
  Future<String?> launchPayload() async {
    if (!await _whenReady()) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return details.notificationResponse?.payload;
    } on Object catch (error) {
      _log('อ่านแจ้งเตือนที่เปิดแอปไม่ได้', error);
      return null;
    }
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {
    if (!await _whenReady()) return;
    try {
      final wanted = {for (final n in notifications) n.id};
      for (final pending in await _plugin.pendingNotificationRequests()) {
        if (!wanted.contains(pending.id)) await _plugin.cancel(id: pending.id);
      }
      // ไม่มีสิทธิ์เตือนตรงเวลา (Android 14 ขึ้นไปต้องให้ผู้ใช้เปิดเอง) ก็ยัง
      // เตือนได้ แค่ระบบอาจเลื่อนไปไม่กี่นาที
      final exact = await _plugin.canScheduleExactNotifications() ?? false;
      final mode = exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      for (final notification in notifications) {
        await _schedule(notification, mode);
      }
    } on Object catch (error) {
      _log('จัดคิวแจ้งเตือนไม่สำเร็จ', error);
    }
  }

  Future<void> _schedule(
    ScheduledNotification notification,
    AndroidScheduleMode mode,
  ) async {
    final at = tz.TZDateTime.from(notification.at, tz.local);
    // เวลาเตือนเพิ่งผ่านไประหว่างคำนวณกับจัดคิว plugin จะโยนแล้วตัวที่เหลือ
    // ไม่ถูกจัด ข้ามตัวนี้ไปก่อน
    if (!at.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      scheduledDate: at,
      payload: notification.payload,
      notificationDetails: _details(notification),
      scheduleMode: mode,
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    if (!await _whenReady()) return false;
    try {
      return await _plugin.requestNotificationsPermission() ?? false;
    } on Object catch (error) {
      _log('ขอสิทธิ์แจ้งเตือนไม่สำเร็จ', error);
      return false;
    }
  }

  @override
  Future<void> close() => _taps.close();
}

AndroidNotificationDetails _details(ScheduledNotification notification) =>
    switch (notification.channel) {
      NotificationChannelKind.events => AndroidNotificationDetails(
        'events',
        'นัดหมาย',
        channelDescription: 'เตือนก่อนนัดเริ่มหรือก่อนออกเดินทาง',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.event,
        color: timeAccent.hex,
        // เนื้อหานัดออนไซต์มีสองบรรทัด แบบปกติตัดเหลือบรรทัดเดียว
        styleInformation: BigTextStyleInformation(notification.body),
      ),
    };

void _log(String message, Object error) =>
    developer.log(message, name: 'notifications', error: error);
