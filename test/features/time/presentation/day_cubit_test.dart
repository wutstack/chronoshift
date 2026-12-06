import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEventRepository extends Mock implements EventRepository {}

const _nine = Duration(hours: 9);
const _ten = Duration(hours: 10);

final _june9 = DateTime(2026, 6, 9);
final _june10 = DateTime(2026, 6, 10);

Event _event({String id = 'e1', String title = 'สแตนด์อัพทีม'}) {
  final now = DateTime.utc(2026, 8, 24);
  return Event(
    id: id,
    title: title,
    date: _june9,
    start: _nine,
    end: _ten,
    kind: EventKind.online,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late _MockEventRepository repository;

  setUpAll(() {
    registerFallbackValue(_event());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(EventKind.online);
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repository = _MockEventRepository();
  });

  DayCubit buildCubit({DateTime? initialDate}) => DayCubit(
    watchEventsByDate: WatchEventsByDate(repository),
    createEvent: CreateEvent(repository),
    updateEvent: UpdateEvent(repository),
    deleteEvent: DeleteEvent(repository),
    initialDate: initialDate ?? _june9,
  );

  void stubEmpty() {
    when(() => repository.watchByDate(any())).thenAnswer(
      (_) => const Stream.empty(),
    );
  }

  group('สถานะเริ่มต้น', () {
    test('เริ่มที่วันที่ที่ให้มา และยังไม่มีนัด', () {
      stubEmpty();
      final cubit = buildCubit();

      expect(cubit.state.date, _june9);
      expect(
        cubit.state.events,
        isNull,
        reason: 'null = ยังไม่โหลด ต่างจากรายการว่างที่แปลว่าวันนั้นไม่มีนัด',
      );
    });

    test('ไม่ได้ระบุวันมา ใช้วันปัจจุบันแบบตัดเวลาออก', () {
      stubEmpty();
      final cubit = DayCubit(
        watchEventsByDate: WatchEventsByDate(repository),
        createEvent: CreateEvent(repository),
        updateEvent: UpdateEvent(repository),
        deleteEvent: DeleteEvent(repository),
          );

      final now = DateTime.now();
      expect(cubit.state.date, DateTime(now.year, now.month, now.day));
    });
  });

  blocTest<DayCubit, DayState>(
    'start() แล้วนัดของวันนั้นไหลเข้ามา',
    setUp: () {
      when(() => repository.watchByDate(_june9)).thenAnswer(
        (_) => Stream.fromIterable([
          <Event>[],
          [_event()],
        ]),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.start(),
    expect: () => [
      DayState(date: _june9, events: const []),
      DayState(date: _june9, events: [_event()]),
    ],
  );

  blocTest<DayCubit, DayState>(
    'start() ซ้ำไม่ได้เปิดสตรีมซ้ำ',
    setUp: stubEmpty,
    build: buildCubit,
    act: (cubit) => cubit
      ..start()
      ..start(),
    verify: (_) => verify(() => repository.watchByDate(_june9)).called(1),
  );

  group('selectDate', () {
    blocTest<DayCubit, DayState>(
      'เปลี่ยนวันแล้วรายการนัดถูกล้าง ไม่ใช่ค้างของวันเดิมไว้',
      setUp: () {
        when(() => repository.watchByDate(_june9)).thenAnswer(
          (_) => Stream.value([_event()]),
        );
        when(() => repository.watchByDate(_june10)).thenAnswer(
          (_) => const Stream.empty(),
        );
      },
      build: buildCubit,
      act: (cubit) async {
        cubit.start();
        await Future<void>.delayed(Duration.zero);
        cubit.selectDate(_june10);
      },
      expect: () => [
        DayState(date: _june9, events: [_event()]),
        DayState(date: _june10),
      ],
    );

    blocTest<DayCubit, DayState>(
      'เลือกวันเดิมซ้ำไม่ทำอะไร',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..selectDate(_june9),
      expect: () => <DayState>[],
      verify: (_) => verify(() => repository.watchByDate(_june9)).called(1),
    );

    blocTest<DayCubit, DayState>(
      'เวลาที่ติดมากับวันที่ถูกตัดออก ไม่งั้นเลือกวันเดิมจะนับเป็นวันใหม่',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..selectDate(DateTime(2026, 6, 9, 22, 15)),
      expect: () => <DayState>[],
    );

    test('ค่าที่มาถึงช้าจากวันเก่าไม่ทับรายการของวันใหม่', () async {
      // ผู้ใช้กดลูกศรรัว ๆ แล้วค่าของวันเก่าเพิ่งมาถึง ต้องไม่ไปโผล่ใต้หัว
      // วันที่ของวันใหม่ — เทสต์นี้จับกรณีลืม cancel() สตรีมของวันเก่า
      // ซึ่งทำให้สองวันแย่งกัน emit ทับกันไปมา
      final slow = StreamController<List<Event>>();
      when(() => repository.watchByDate(_june9)).thenAnswer((_) => slow.stream);
      when(
        () => repository.watchByDate(_june10),
      ).thenAnswer((_) => const Stream.empty());

      final cubit = buildCubit()..start();
      expect(slow.hasListener, isTrue, reason: 'start() ต้อง subscribe ทันที');
      cubit.selectDate(_june10);
      slow.add([_event()]);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, DayState(date: _june10));
      await slow.close();
      await cubit.close();
    });

    test('เปิดวันใหม่ได้ทันทีแม้ stream วันเก่ายัง cancel ไม่เสร็จ', () async {
      final cancelOld = Completer<void>();
      final oldStream = StreamController<List<Event>>(
        onCancel: () => cancelOld.future,
      );
      when(
        () => repository.watchByDate(_june9),
      ).thenAnswer((_) => oldStream.stream);
      when(
        () => repository.watchByDate(_june10),
      ).thenAnswer((_) => const Stream.empty());

      final cubit = buildCubit()..start();
      expect(oldStream.hasListener, isTrue);

      cubit.selectDate(_june10);
      verify(() => repository.watchByDate(_june10)).called(1);
      expect(cubit.state.date, _june10);

      cancelOld.complete();
      await oldStream.close();
      await cubit.close();
    });
  });

  group('followToday', () {
    final june11 = DateTime(2026, 6, 11);

    // วันนี้ตอนสร้าง cubit คือ 9 มิ.ย. (initialDate)
    blocTest<DayCubit, DayState>(
      'เปิดวันนี้ค้างไว้ ข้ามวันแล้วเลื่อนเป็นวันใหม่ และฟังนัดของวันใหม่',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..followToday(_june10),
      expect: () => [DayState(date: _june10)],
      verify: (_) => verify(() => repository.watchByDate(_june10)).called(1),
    );

    blocTest<DayCubit, DayState>(
      'ผู้ใช้เลือกวันอื่นไว้เอง ข้ามวันแล้วไม่เลื่อน',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..selectDate(june11)
        ..followToday(_june10),
      expect: () => [DayState(date: june11)],
    );

    blocTest<DayCubit, DayState>(
      'เลื่อนไปวันอื่นแล้วกลับมาวันนี้เอง ยังนับว่าเปิดวันนี้อยู่',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..shiftDate(1)
        ..shiftDate(-1)
        ..followToday(_june10),
      expect: () => [
        DayState(date: _june10),
        DayState(date: _june9),
        DayState(date: _june10),
      ],
    );

    blocTest<DayCubit, DayState>(
      'ตามต่อได้หลายวันติดกัน',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..followToday(_june10)
        ..followToday(june11),
      expect: () => [DayState(date: _june10), DayState(date: june11)],
    );

    blocTest<DayCubit, DayState>(
      'วันเดิม (มีเวลาติดมา) ไม่ทำอะไร',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..followToday(DateTime(2026, 6, 9, 23, 59)),
      expect: () => <DayState>[],
    );

    blocTest<DayCubit, DayState>(
      'เลือกวันอื่นไว้ แล้ววันนี้มาถึงวันนั้นพอดี ตามต่อจากวันนั้น',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..selectDate(_june10)
        ..followToday(_june10)
        ..followToday(june11),
      expect: () => [DayState(date: _june10), DayState(date: june11)],
    );
  });

  group('shiftDate', () {
    blocTest<DayCubit, DayState>(
      'เลื่อนไปวันถัดไปและวันก่อนหน้า',
      setUp: stubEmpty,
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..shiftDate(1)
        ..shiftDate(-2),
      expect: () => [
        DayState(date: _june10),
        DayState(date: DateTime(2026, 6, 8)),
      ],
    );

    blocTest<DayCubit, DayState>(
      'ข้ามเดือนได้ ไม่ใช่ได้วันที่ 32',
      setUp: stubEmpty,
      build: () => buildCubit(initialDate: DateTime(2026, 6, 30)),
      act: (cubit) => cubit
        ..start()
        ..shiftDate(1),
      expect: () => [DayState(date: DateTime(2026, 7))],
    );
  });

  group('การเขียน', () {
    blocTest<DayCubit, DayState>(
      'create ส่งค่าต่อให้ use case',
      setUp: () {
        stubEmpty();
        when(
          () => repository.create(
            title: any(named: 'title'),
            date: any(named: 'date'),
            start: any(named: 'start'),
            end: any(named: 'end'),
            kind: any(named: 'kind'),
            projectId: any(named: 'projectId'),
            meetingLink: any(named: 'meetingLink'),
            travelMinutes: any(named: 'travelMinutes'),
          ),
        ).thenAnswer((_) async => _event());
      },
      build: buildCubit,
      act: (cubit) => cubit.create(
        title: 'พบลูกค้า',
        date: _june9,
        start: _nine,
        end: _ten,
        kind: EventKind.onsite,
        projectId: 'p1',
      ),
      verify: (_) => verify(
        () => repository.create(
          title: 'พบลูกค้า',
          date: _june9,
          start: _nine,
          end: _ten,
          kind: EventKind.onsite,
          projectId: 'p1',
          meetingLink: '',
          travelMinutes: 30,
        ),
      ).called(1),
    );

    blocTest<DayCubit, DayState>(
      'update กับ delete ส่งต่อให้ use case',
      setUp: () {
        stubEmpty();
        when(() => repository.update(any())).thenAnswer((_) async {});
        when(() => repository.delete(any())).thenAnswer((_) async {});
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.update(_event(title: 'ชื่อใหม่'));
        await cubit.delete('e1');
      },
      verify: (_) {
        verify(() => repository.update(any())).called(1);
        verify(() => repository.delete('e1')).called(1);
      },
    );
  });
}
