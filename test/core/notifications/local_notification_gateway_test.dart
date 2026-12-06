import 'package:chronoshifts/core/notifications/local_notification_gateway.dart';
import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

/// plugin ปลอม จำทุกคำสั่งที่ได้รับแทนการคุยกับเครื่อง
class _FakePlugin extends Fake
    implements AndroidFlutterLocalNotificationsPlugin {
  AndroidInitializationSettings? initializedWith;
  DidReceiveNotificationResponseCallback? onResponse;
  Exception? initializeError;
  NotificationAppLaunchDetails? launchDetails;
  List<PendingNotificationRequest> pending = [];
  bool? exactAllowed = true;
  bool? permissionResult = true;
  Exception? permissionError;
  final cancelled = <int>[];
  final scheduled =
      <
        ({
          int id,
          String? title,
          String? body,
          tz.TZDateTime at,
          String? payload,
          AndroidNotificationDetails? details,
          AndroidScheduleMode mode,
        })
      >[];
  int permissionRequests = 0;

  @override
  Future<bool> initialize({
    required AndroidInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async {
    final error = initializeError;
    if (error != null) throw error;
    initializedWith = settings;
    onResponse = onDidReceiveNotificationResponse;
    return true;
  }

  Exception? launchError;
  Exception? pendingError;

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async {
    final error = launchError;
    if (error != null) throw error;
    return launchDetails;
  }

  @override
  Future<List<PendingNotificationRequest>>
  pendingNotificationRequests() async {
    final error = pendingError;
    if (error != null) throw error;
    return pending;
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelled.add(id);
  }

  @override
  Future<bool?> canScheduleExactNotifications() async => exactAllowed;

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    AndroidNotificationDetails? notificationDetails,
    AndroidScheduleMode scheduleMode = AndroidScheduleMode.exact,
  }) async {
    scheduled.add((
      id: id,
      title: title,
      body: body,
      at: scheduledDate,
      payload: payload,
      details: notificationDetails,
      mode: scheduleMode,
    ));
  }

  @override
  Future<bool?> requestNotificationsPermission() async {
    permissionRequests++;
    final error = permissionError;
    if (error != null) throw error;
    return permissionResult;
  }
}

ScheduledNotification _notification(int id, DateTime at) =>
    ScheduledNotification(
      id: id,
      at: at,
      title: 'ประชุม เริ่มใน 15 นาที',
      body: '14:00–15:00 · ออนไลน์',
      channel: NotificationChannelKind.events,
      payload: 'agenda:2026-12-06',
    );

void main() {
  late _FakePlugin plugin;
  late LocalNotificationGateway gateway;

  setUp(() {
    plugin = _FakePlugin();
    gateway = LocalNotificationGateway(
      plugin: plugin,
      localTimezone: () async => 'Asia/Bangkok',
    );
  });

  tearDown(() => gateway.close());

  group('initialize', () {
    test('ตั้งเขตเวลาของเครื่องและไอคอนแจ้งเตือน เรียกซ้ำได้', () async {
      await gateway.initialize();
      await gateway.initialize();

      expect(tz.local.name, 'Asia/Bangkok');
      expect(plugin.initializedWith?.defaultIcon, notificationIcon);
    });

    test('อ่านเขตเวลาไม่ได้ก็ยังใช้แจ้งเตือนได้ด้วย UTC', () async {
      gateway = LocalNotificationGateway(
        plugin: plugin,
        localTimezone: () async => 'Mars/Olympus',
      );
      await gateway.initialize();

      expect(tz.local, tz.UTC);
      expect(plugin.initializedWith, isNotNull);
    });

    test('plugin เตรียมไม่สำเร็จ ทุกอย่างกลายเป็นไม่ทำอะไร ไม่โยน', () async {
      plugin.initializeError = Exception('ไม่มี plugin');
      await gateway.initialize();
      await gateway.replaceAll([
        _notification(1, DateTime.now().add(const Duration(hours: 1))),
      ]);

      expect(await gateway.launchPayload(), isNull);
      expect(await gateway.requestNotificationsPermission(), isFalse);
      expect(plugin.scheduled, isEmpty);
      expect(plugin.permissionRequests, 0);
    });

    test('ยังไม่ initialize ก็ไม่แตะ plugin', () async {
      await gateway.replaceAll([
        _notification(1, DateTime.now().add(const Duration(hours: 1))),
      ]);

      expect(await gateway.launchPayload(), isNull);
      expect(plugin.scheduled, isEmpty);
    });
  });

  group('replaceAll', () {
    setUp(() => gateway.initialize());

    test('ยกเลิกตัวที่ไม่อยู่ในชุดใหม่ แล้วจัดทุกตัวในชุด', () async {
      plugin.pending = [
        const PendingNotificationRequest(1, 'เก่า', null, null),
        const PendingNotificationRequest(2, 'ยังอยู่', null, null),
      ];
      final at = DateTime.now().add(const Duration(hours: 2));

      await gateway.replaceAll([_notification(2, at), _notification(3, at)]);

      expect(plugin.cancelled, [1]);
      expect(plugin.scheduled.map((s) => s.id), [2, 3]);
    });

    test('ส่งเวลา ข้อความ payload และ channel นัดหมายครบ', () async {
      final at = DateTime.now().add(const Duration(hours: 2));
      await gateway.replaceAll([_notification(7, at)]);

      final scheduled = plugin.scheduled.single;
      expect(scheduled.at.isAtSameMomentAs(at), isTrue);
      expect(scheduled.title, 'ประชุม เริ่มใน 15 นาที');
      expect(scheduled.body, '14:00–15:00 · ออนไลน์');
      expect(scheduled.payload, 'agenda:2026-12-06');
      final details = scheduled.details!;
      expect(details.channelId, 'events');
      expect(details.channelName, 'นัดหมาย');
      expect(details.importance, Importance.high);
      expect(details.category, AndroidNotificationCategory.event);
      expect(details.color, timeAccent.hex);
      expect(
        (details.styleInformation! as BigTextStyleInformation).bigText,
        '14:00–15:00 · ออนไลน์',
      );
    });

    test('มีสิทธิ์ตรงเวลาจัดแบบตรงนาที ไม่มีก็จัดแบบไม่ตรงนาที', () async {
      final at = DateTime.now().add(const Duration(hours: 2));
      await gateway.replaceAll([_notification(1, at)]);
      plugin.exactAllowed = false;
      await gateway.replaceAll([_notification(1, at)]);
      plugin.exactAllowed = null;
      await gateway.replaceAll([_notification(1, at)]);

      expect(plugin.scheduled.map((s) => s.mode), [
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
      ]);
    });

    test('ตัวที่เวลาผ่านไปแล้วถูกข้าม ตัวที่เหลือยังถูกจัด', () async {
      await gateway.replaceAll([
        _notification(1, DateTime.now().subtract(const Duration(minutes: 1))),
        _notification(2, DateTime.now().add(const Duration(hours: 1))),
      ]);

      expect(plugin.scheduled.map((s) => s.id), [2]);
    });

    test('เครื่องตอบผิดพลาดระหว่างจัดคิว ไม่โยนออกมา', () async {
      plugin.pendingError = Exception('channel ปิด');

      await expectLater(
        gateway.replaceAll([
          _notification(1, DateTime.now().add(const Duration(hours: 1))),
        ]),
        completes,
      );
      expect(plugin.scheduled, isEmpty);
    });

    test('ชุดว่างคือยกเลิกทั้งหมด', () async {
      plugin.pending = [const PendingNotificationRequest(5, null, null, null)];
      await gateway.replaceAll(const []);

      expect(plugin.cancelled, [5]);
      expect(plugin.scheduled, isEmpty);
    });
  });

  group('การแตะแจ้งเตือน', () {
    setUp(() => gateway.initialize());

    test('แตะตอนแอปเปิดอยู่ได้ payload ทาง taps', () async {
      final taps = <String>[];
      final subscription = gateway.taps.listen(taps.add);

      plugin.onResponse!(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'agenda:2026-12-06',
        ),
      );
      plugin.onResponse!(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(taps, ['agenda:2026-12-06']);
      await subscription.cancel();
    });

    test('แอปเปิดเพราะแตะแจ้งเตือน ได้ payload นั้น', () async {
      plugin.launchDetails = const NotificationAppLaunchDetails(
        true,
        notificationResponse: NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'agenda:2026-12-10',
        ),
      );

      expect(await gateway.launchPayload(), 'agenda:2026-12-10');
    });

    test('อ่านแจ้งเตือนที่เปิดแอปไม่ได้ ถือว่าไม่มี ไม่โยน', () async {
      plugin.launchError = Exception('ไม่มี intent');

      expect(await gateway.launchPayload(), isNull);
    });

    test('แอปเปิดเองตามปกติ ไม่มี payload', () async {
      plugin.launchDetails = const NotificationAppLaunchDetails(false);
      expect(await gateway.launchPayload(), isNull);

      plugin.launchDetails = null;
      expect(await gateway.launchPayload(), isNull);
    });
  });

  group('requestNotificationsPermission', () {
    setUp(() => gateway.initialize());

    test('คืนผลของระบบ ไม่รู้ผลถือว่าไม่ได้', () async {
      expect(await gateway.requestNotificationsPermission(), isTrue);
      plugin.permissionResult = null;
      expect(await gateway.requestNotificationsPermission(), isFalse);
    });

    test('ระบบโยนข้อผิดพลาดก็คืนไม่ได้สิทธิ์ ไม่ล้ม', () async {
      plugin.permissionError = Exception('ไม่มีหน้าต่าง');
      expect(await gateway.requestNotificationsPermission(), isFalse);
    });
  });

  test('NoopNotificationGateway ไม่ทำอะไรและไม่โยน', () async {
    const noop = NoopNotificationGateway();
    await noop.initialize();
    await noop.replaceAll([_notification(1, DateTime.now())]);

    expect(await noop.launchPayload(), isNull);
    expect(await noop.requestNotificationsPermission(), isFalse);
    expect(await noop.taps.isEmpty, isTrue);
    await noop.close();
  });

  test('ScheduledNotification เท่ากันเมื่อทุกช่องเท่ากัน', () {
    final at = DateTime(2026, 12, 6, 9);
    expect(_notification(1, at), _notification(1, at));
    expect(_notification(1, at).hashCode, _notification(1, at).hashCode);
    expect(_notification(1, at), isNot(_notification(2, at)));
    expect(_notification(1, at).toString(), contains('1'));
  });
}
