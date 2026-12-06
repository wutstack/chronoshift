import 'dart:async';

import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/reminders/application/reminder_scheduler.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:flutter_test/flutter_test.dart';

// เทสต์นี้ใช้ test() ธรรมดากับตัวจับเวลาปลอม ไม่ใช้ testWidgets: ใน
// testWidgets ถ้าตัวเทสต์ await การยกเลิก StreamSubscription (ที่ close()
// ทำ) เทสต์จะไม่จบ ดู docs/troubleshooting/flutter-widget-test-teardown-hang.md

final _utc = DateTime.utc(2026, 11, 30);

Event _event(String id, DateTime date, {int hour = 10}) => Event(
  id: id,
  title: id,
  date: date,
  start: Duration(hours: hour),
  end: Duration(hours: hour + 1),
  kind: EventKind.online,
  createdAt: _utc,
  updatedAt: _utc,
);

/// คืนสตรีมที่เทสต์ป้อนนัดเองได้ และจำว่าถูกขอช่วงวันไหน
class _FakeEvents implements EventRepository {
  final windows = <(DateTime, DateTime)>[];
  final controllers = <StreamController<List<Event>>>[];

  StreamController<List<Event>> get latest => controllers.last;

  @override
  Stream<List<Event>> watchBetween(DateTime from, DateTime to) {
    windows.add((from, to));
    final controller = StreamController<List<Event>>();
    controllers.add(controller);
    return controller.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeGateway extends NoopNotificationGateway {
  final calls = <List<ScheduledNotification>>[];
  Exception? failNext;
  Completer<void>? hold;

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {
    calls.add(notifications);
    final error = failNext;
    if (error != null) {
      failNext = null;
      throw error;
    }
    await hold?.future;
  }
}

/// ตัวจับเวลาปลอม เทสต์สั่งให้ยิงเอง
class _FakeTimer implements Timer {
  _FakeTimer(this.duration, this._run);

  final Duration duration;
  final void Function() _run;
  bool _active = true;

  void fire() {
    if (!_active) return;
    _active = false;
    _run();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

/// ให้สตรีมและ Future ที่ค้างอยู่ทำงานจนหมด
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _FakeEvents events;
  late _FakeGateway gateway;
  late DateTime now;
  late List<_FakeTimer> timers;
  late ReminderScheduler scheduler;

  void build() {
    scheduler = ReminderScheduler(
      WatchEventsBetween(events),
      gateway,
      clock: () => now,
      createTimer: (duration, run) {
        final timer = _FakeTimer(duration, run);
        timers.add(timer);
        return timer;
      },
    );
  }

  Iterable<_FakeTimer> active(Duration duration) =>
      timers.where((t) => t.isActive && t.duration == duration);

  /// ยิงตัวจับเวลาที่รวบการเปลี่ยนอยู่ แล้วรอให้จัดคิวเสร็จ
  Future<void> flushDebounce() async {
    await _settle();
    for (final timer in active(scheduler.debounce).toList()) {
      timer.fire();
    }
    await _settle();
  }

  /// ป้อนนัดแล้วรอให้จัดคิวเสร็จ
  Future<void> emit(List<Event> list) async {
    events.latest.add(list);
    await flushDebounce();
  }

  setUp(() {
    events = _FakeEvents();
    gateway = _FakeGateway();
    now = DateTime(2026, 12, 6, 9);
    timers = [];
    build();
  });

  tearDown(() => scheduler.close());

  test('ฟังนัดตั้งแต่วันนี้ถึง 15 วันข้างหน้า', () {
    scheduler.start();

    expect(events.windows, [(DateTime(2026, 12, 6), DateTime(2026, 12, 21))]);
  });

  test('ยังไม่ได้นัดก็ยังไม่แตะคิว', () async {
    scheduler.start();
    await flushDebounce();

    expect(gateway.calls, isEmpty);
  });

  test('นัดมาแล้วจัดคิวการเตือนเป็นแจ้งเตือนของ channel นัดหมาย', () async {
    scheduler.start();
    await emit([_event('a', DateTime(2026, 12, 6))]);

    final scheduled = gateway.calls.single.single;
    expect(scheduled.id, reminderId('event:a'));
    expect(scheduled.at, DateTime(2026, 12, 6, 9, 45));
    expect(scheduled.title, 'a เริ่มใน 15 นาที');
    expect(scheduled.body, '10:00–11:00 · ออนไลน์');
    expect(scheduled.channel, NotificationChannelKind.events);
    expect(scheduled.payload, 'agenda:2026-12-06');
  });

  test('การเปลี่ยนที่มาติดกันรวบเป็นครั้งเดียวด้วยข้อมูลล่าสุด', () async {
    scheduler.start();
    events.latest
      ..add([_event('a', DateTime(2026, 12, 6))])
      ..add([_event('b', DateTime(2026, 12, 7))]);
    await _settle();
    events.latest.add([_event('c', DateTime(2026, 12, 8))]);
    await flushDebounce();

    expect(gateway.calls, hasLength(1));
    expect(gateway.calls.single.single.id, reminderId('event:c'));
    expect(active(scheduler.debounce), isEmpty);
  });

  test('รวบการเปลี่ยนนาน debounce', () {
    expect(scheduler.debounce, const Duration(milliseconds: 300));
  });

  test('นัดหมดก็ล้างคิวเหลือว่าง (เช่น สลับไปตัวตนที่ไม่มีนัด)', () async {
    scheduler.start();
    await emit([_event('a', DateTime(2026, 12, 6))]);
    await emit(const []);

    expect(gateway.calls.last, isEmpty);
  });

  test('กลับมาหน้าแอปวันเดิม: จัดใหม่ การเตือนที่เลยไปแล้วหลุด', () async {
    scheduler.start();
    await emit([
      _event('a', DateTime(2026, 12, 6)),
      _event('b', DateTime(2026, 12, 6), hour: 15),
    ]);
    expect(gateway.calls.last, hasLength(2));

    now = DateTime(2026, 12, 6, 12);
    scheduler.onResume();
    await flushDebounce();

    expect(gateway.calls, hasLength(2));
    expect(gateway.calls.last.single.id, reminderId('event:b'));
    expect(events.windows, hasLength(1));
  });

  test('กลับมาหน้าแอปข้ามวันแล้ว: เลื่อนช่วงวันที่ฟังและเลิกฟังช่วงเก่า', () {
    scheduler.start();
    now = DateTime(2026, 12, 8, 7);
    scheduler.onResume();

    expect(events.windows.last, (
      DateTime(2026, 12, 8),
      DateTime(2026, 12, 23),
    ));
    expect(events.controllers.first.hasListener, isFalse);
  });

  test('ตั้งตัวจับเวลาไว้ถึงเที่ยงคืน ถึงแล้วเลื่อนช่วงวันเอง', () async {
    now = DateTime(2026, 12, 6, 23, 59);
    build();
    scheduler.start();

    final midnight = timers.single;
    expect(midnight.duration, const Duration(minutes: 1));

    now = DateTime(2026, 12, 7);
    midnight.fire();

    expect(events.windows.last, (
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 22),
    ));
    expect(active(const Duration(days: 1)), hasLength(1));

    await emit([_event('a', DateTime(2026, 12, 7))]);
    expect(gateway.calls.single.single.id, reminderId('event:a'));
  });

  test('ยังไม่ start ก็ไม่ทำอะไรตอนกลับมาหน้าแอป', () async {
    scheduler.onResume();
    await _settle();

    expect(events.windows, isEmpty);
    expect(timers, isEmpty);
  });

  test('start ซ้ำไม่เปิดสตรีมซ้อน', () {
    scheduler
      ..start()
      ..start();

    expect(events.windows, hasLength(1));
  });

  test('จัดคิวพลาดครั้งหนึ่งแล้วครั้งต่อไปยังทำงาน', () async {
    gateway.failNext = Exception('เครื่องไม่ตอบ');
    scheduler.start();
    await emit([_event('a', DateTime(2026, 12, 6))]);
    await emit([_event('b', DateTime(2026, 12, 6))]);

    expect(gateway.calls, hasLength(2));
    expect(gateway.calls.last.single.id, reminderId('event:b'));
  });

  test('ข้อมูลเปลี่ยนระหว่างกำลังจัดคิว ทำต่ออีกรอบด้วยข้อมูลใหม่', () async {
    gateway.hold = Completer<void>();
    scheduler.start();
    await emit([_event('a', DateTime(2026, 12, 6))]);
    await emit([_event('b', DateTime(2026, 12, 6))]);
    expect(gateway.calls, hasLength(1));

    gateway.hold!.complete();
    gateway.hold = null;
    await _settle();

    expect(gateway.calls, hasLength(2));
    expect(gateway.calls.last.single.id, reminderId('event:b'));
  });

  test('ปิดแล้วไม่จัดคิวอีก เลิกฟังนัด และยกเลิกตัวจับเวลา', () async {
    scheduler.start();
    events.latest.add([_event('a', DateTime(2026, 12, 6))]);
    await _settle();
    await scheduler.close();

    expect(timers.where((t) => t.isActive), isEmpty);
    await flushDebounce();
    expect(gateway.calls, isEmpty);
    expect(events.latest.hasListener, isFalse);

    scheduler
      ..start()
      ..onResume();
    expect(events.windows, hasLength(1));
  });
}
