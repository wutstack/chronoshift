import 'dart:async';

import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTasks extends Mock implements TaskRepository {}

class _MockEvents extends Mock implements EventRepository {}

class _MockSubscriptions extends Mock implements SubscriptionRepository {}

final _stamp = DateTime.utc(2026, 12);

Task _task(String title, DateTime end) => Task(
  id: title,
  title: title,
  done: false,
  endDate: end,
  createdAt: _stamp,
  updatedAt: _stamp,
);

Event _event(String title, DateTime date) => Event(
  id: title,
  title: title,
  date: date,
  start: const Duration(hours: 10),
  end: const Duration(hours: 11),
  kind: EventKind.online,
  createdAt: _stamp,
  updatedAt: _stamp,
);

Subscription _sub(String name, DateTime next) => Subscription(
  id: name,
  name: name,
  category: SubCategory.other,
  billingCycle: BillingCycle.monthly,
  price: 100,
  nextBillingDate: next,
  createdAt: _stamp,
  updatedAt: _stamp,
);

void main() {
  late _MockTasks tasks;
  late _MockEvents events;
  late _MockSubscriptions subscriptions;
  late StreamController<List<Task>> taskStream;
  late StreamController<List<Subscription>> subStream;
  late Map<DateTime, StreamController<List<Event>>> eventStreams;
  late DateTime now;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    tasks = _MockTasks();
    events = _MockEvents();
    subscriptions = _MockSubscriptions();
    taskStream = StreamController<List<Task>>();
    subStream = StreamController<List<Subscription>>();
    eventStreams = {};
    now = DateTime(2026, 12, 4, 8, 12, 30);

    when(() => tasks.watchAll()).thenAnswer((_) => taskStream.stream);
    when(() => subscriptions.watchAll()).thenAnswer((_) => subStream.stream);
    when(() => events.watchByDate(any())).thenAnswer(
      (invocation) => eventStreams
          .putIfAbsent(
            invocation.positionalArguments.single as DateTime,
            StreamController<List<Event>>.new,
          )
          .stream,
    );
  });

  TodayCubit build() => TodayCubit(
    watchTasks: WatchTasks(tasks),
    watchEventsByDate: WatchEventsByDate(events),
    watchSubscriptions: WatchSubscriptions(subscriptions),
    clock: () => now,
  );

  /// ให้ listener ของสตรีมได้ทำงานก่อนอ่าน state
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('ยังไม่มี digest จนกว่าข้อมูลทั้งสามชุดจะมาครบ', () async {
    final cubit = build()..start();
    addTearDown(cubit.close);

    taskStream.add([_task('ส่งงาน', DateTime(2026, 12, 4))]);
    eventStreams[DateTime(2026, 12, 4)]!.add([]);
    await flush();
    expect(cubit.state.digest(hideSub: false), isNull);

    subStream.add([]);
    await flush();
    final digest = cubit.state.digest(hideSub: false)!;
    expect(digest.tasks.items.single.task.title, 'ส่งงาน');
    expect(digest.today, DateTime(2026, 12, 4));
  });

  test('ฟังนัดของวันนี้ ไม่ใช่วันอื่น', () {
    final cubit = build()..start();
    addTearDown(cubit.close);

    verify(() => events.watchByDate(DateTime(2026, 12, 4))).called(1);
  });

  test('start ซ้ำไม่เปิดสตรีมซ้อน', () {
    final cubit = build()
      ..start()
      ..start();
    addTearDown(cubit.close);

    verify(() => tasks.watchAll()).called(1);
    verify(() => events.watchByDate(any())).called(1);
  });

  test('ซ่อน Sub แล้วไม่มีอะไรเกี่ยวกับบริการ', () async {
    final cubit = build()..start();
    addTearDown(cubit.close);
    taskStream.add([]);
    eventStreams[DateTime(2026, 12, 4)]!.add([]);
    subStream.add([_sub('ซับ', DateTime(2026, 12, 6))]);
    await flush();

    expect(cubit.state.digest(hideSub: false)!.charges.total, 1);
    final hidden = cubit.state.digest(hideSub: true)!;
    expect(hidden.charges.isEmpty, isTrue);
    expect(hidden.chargedThisMonth, 0);
  });

  test('refresh วันเดียวกันเลื่อนเวลา แต่คงนัดเดิมไว้', () async {
    final cubit = build()..start();
    addTearDown(cubit.close);
    eventStreams[DateTime(2026, 12, 4)]!.add([
      _event('ประชุม', DateTime(2026, 12, 4)),
    ]);
    await flush();

    now = DateTime(2026, 12, 4, 9, 45);
    cubit.refresh();

    expect(cubit.state.now, now);
    expect(cubit.state.events, hasLength(1));
  });

  test('ข้ามเที่ยงคืนแล้วทิ้งนัดเมื่อวานและฟังนัดของวันใหม่', () async {
    final cubit = build()..start();
    addTearDown(cubit.close);
    final yesterday = eventStreams[DateTime(2026, 12, 4)]!
      ..add([_event('เมื่อวาน', DateTime(2026, 12, 4))]);
    await flush();

    now = DateTime(2026, 12, 5, 0, 1);
    cubit.refresh();
    expect(cubit.state.events, isNull);
    verify(() => events.watchByDate(DateTime(2026, 12, 5))).called(1);

    // ค่าที่มาช้าจากสตรีมของเมื่อวานต้องไม่ทับนัดของวันใหม่
    yesterday.add([_event('มาช้า', DateTime(2026, 12, 4))]);
    eventStreams[DateTime(2026, 12, 5)]!.add([
      _event('วันใหม่', DateTime(2026, 12, 5)),
    ]);
    await flush();
    expect(cubit.state.events!.map((e) => e.title), ['วันใหม่']);
  });

  test('อ่านนาฬิกาใหม่เองที่ต้นนาทีถัดไป', () async {
    now = DateTime(2026, 12, 4, 8, 12, 59, 950);
    final cubit = build()
      ..start()
      ..startTicking();
    addTearDown(cubit.close);

    final later = DateTime(2026, 12, 4, 8, 13, 0, 10);
    now = later;
    await Future<void>.delayed(const Duration(milliseconds: 150));

    expect(cubit.state.now, later);
  });

  test('หยุดตัวจับเวลาแล้วไม่อ่านนาฬิกาเองอีก', () async {
    now = DateTime(2026, 12, 4, 8, 12, 59, 950);
    final cubit = build()
      ..start()
      ..startTicking()
      ..stopTicking();
    addTearDown(cubit.close);

    now = DateTime(2026, 12, 4, 8, 13, 0, 10);
    await Future<void>.delayed(const Duration(milliseconds: 150));

    expect(cubit.state.now, DateTime(2026, 12, 4, 8, 12, 59, 950));
  });

  test('ปิดแล้วเลิกฟังทุกสตรีมและตัวจับเวลาไม่ยิงอีก', () async {
    now = DateTime(2026, 12, 4, 8, 12, 59, 950);
    final cubit = build()
      ..start()
      ..startTicking();
    await cubit.close();

    expect(taskStream.hasListener, isFalse);
    expect(subStream.hasListener, isFalse);
    expect(eventStreams[DateTime(2026, 12, 4)]!.hasListener, isFalse);

    now = DateTime(2026, 12, 4, 8, 14);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    cubit.refresh();
    expect(cubit.state.now, isNot(now));
  });
}
