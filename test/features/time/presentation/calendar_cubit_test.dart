import 'dart:async';

import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/calendar_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEventRepository extends Mock implements EventRepository {}

final _december = DateTime(2026, 12);
final _december31 = DateTime(2026, 12, 31);
final _january = DateTime(2027);
final _january31 = DateTime(2027, 1, 31);

Event _event(String id, DateTime date) {
  final now = DateTime.utc(2026, 12);
  return Event(
    id: id,
    title: id,
    date: date,
    start: const Duration(hours: 9),
    end: const Duration(hours: 10),
    kind: EventKind.online,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late _MockEventRepository repository;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() => repository = _MockEventRepository());

  CalendarCubit buildCubit() => CalendarCubit(
    watchEventsBetween: WatchEventsBetween(repository),
    initialMonth: DateTime(2026, 6, 9),
  );

  test('ยังไม่ฟังอะไรจนกว่าจะเปิดปฏิทิน', () async {
    final cubit = buildCubit();
    addTearDown(cubit.close);

    expect(cubit.state.month, DateTime(2026, 6));
    expect(cubit.state.events, isNull);
    verifyNever(() => repository.watchBetween(any(), any()));
  });

  test('เปิดเดือนของวันที่ แล้วฟังตั้งแต่วันที่ 1 ถึงวันสุดท้าย', () async {
    final december = StreamController<List<Event>>();
    addTearDown(december.close);
    when(
      () => repository.watchBetween(_december, _december31),
    ).thenAnswer((_) => december.stream);
    final cubit = buildCubit();
    addTearDown(cubit.close);

    cubit.show(DateTime(2026, 12, 4, 15, 30));
    expect(cubit.state.month, _december);
    expect(cubit.state.events, isNull);

    final events = [_event('a', DateTime(2026, 12, 4))];
    december.add(events);
    await pumpEventQueue();

    expect(cubit.state.events, events);
    expect(cubit.state.covers(DateTime(2026, 12, 20)), isTrue);
    expect(cubit.state.covers(DateTime(2027, 1, 2)), isFalse);
  });

  test('เปิดเดือนเดิมซ้ำไม่เปิด query ใหม่และไม่ล้างนัดที่มีอยู่', () async {
    when(
      () => repository.watchBetween(_december, _december31),
    ).thenAnswer((_) => Stream.value([_event('a', DateTime(2026, 12, 4))]));
    final cubit = buildCubit();
    addTearDown(cubit.close);

    cubit.show(DateTime(2026, 12, 4));
    await pumpEventQueue();
    cubit.show(DateTime(2026, 12, 28));
    await pumpEventQueue();

    expect(cubit.state.events, hasLength(1));
    verify(() => repository.watchBetween(_december, _december31)).called(1);
  });

  test(
    'เลื่อนเดือนแล้วสลับช่วงที่ฟัง ค่าที่มาช้าจากเดือนเดิมถูกทิ้ง',
    () async {
      final december = StreamController<List<Event>>();
      final january = StreamController<List<Event>>();
      addTearDown(december.close);
      addTearDown(january.close);
      when(
        () => repository.watchBetween(_december, _december31),
      ).thenAnswer((_) => december.stream);
      when(
        () => repository.watchBetween(_january, _january31),
      ).thenAnswer((_) => january.stream);
      final cubit = buildCubit();
      addTearDown(cubit.close);

      cubit
        ..show(_december)
        ..shift(1);
      expect(cubit.state.month, _january);
      expect(cubit.state.events, isNull);

      december.add([_event('ธันวา', DateTime(2026, 12, 4))]);
      await pumpEventQueue();
      expect(cubit.state.events, isNull);

      january.add([_event('มกรา', DateTime(2027, 1, 2))]);
      await pumpEventQueue();
      expect(cubit.state.events!.single.title, 'มกรา');
      expect(december.hasListener, isFalse);
    },
  );

  test('เลื่อนย้อนข้ามปี', () async {
    when(
      () => repository.watchBetween(any(), any()),
    ).thenAnswer((_) => const Stream.empty());
    final cubit = buildCubit();
    addTearDown(cubit.close);

    cubit
      ..show(_january)
      ..shift(-1);

    expect(cubit.state.month, _december);
    verify(() => repository.watchBetween(_december, _december31)).called(1);
  });

  test('ปิด cubit แล้วเลิกฟัง', () async {
    final december = StreamController<List<Event>>();
    addTearDown(december.close);
    when(
      () => repository.watchBetween(_december, _december31),
    ).thenAnswer((_) => december.stream);
    final cubit = buildCubit()..show(_december);

    await cubit.close();

    expect(december.hasListener, isFalse);
  });
}
