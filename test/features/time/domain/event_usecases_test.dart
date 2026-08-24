// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEventRepository extends Mock implements EventRepository {}

const _nine = Duration(hours: 9);
const _ten = Duration(hours: 10);

Event _event({
  String title = 'สแตนด์อัพทีม',
  Duration start = _nine,
  Duration end = _ten,
  String meetingLink = '',
}) {
  final now = DateTime.utc(2026, 8, 24);
  return Event(
    id: 'e1',
    title: title,
    date: DateTime(2026, 6, 9),
    start: start,
    end: end,
    kind: EventKind.online,
    meetingLink: meetingLink,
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

  group('WatchEventsByDate', () {
    test('ส่งต่อสตรีมของวันที่ขอ', () {
      final events = [_event()];
      when(
        () => repository.watchByDate(DateTime(2026, 6, 9)),
      ).thenAnswer((_) => Stream.value(events));

      expect(
        WatchEventsByDate(repository)(DateTime(2026, 6, 9)),
        emits(events),
      );
    });
  });

  group('CreateEvent', () {
    test('ตัดช่องว่างหัวท้ายของชื่อและลิงก์ก่อนบันทึก', () async {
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

      await CreateEvent(repository)(
        title: '  พบลูกค้า  ',
        date: DateTime(2026, 6, 9),
        start: _nine,
        end: _ten,
        kind: EventKind.online,
        meetingLink: '  https://meet.example.com/a  ',
      );

      verify(
        () => repository.create(
          title: 'พบลูกค้า',
          date: DateTime(2026, 6, 9),
          start: _nine,
          end: _ten,
          kind: EventKind.online,
          projectId: null,
          meetingLink: 'https://meet.example.com/a',
          travelMinutes: 30,
        ),
      ).called(1);
    });

    test('เวลาจบมาก่อนเวลาเริ่ม โยนและไม่แตะ repository', () {
      expect(
        () => CreateEvent(repository)(
          title: 'พบลูกค้า',
          date: DateTime(2026, 6, 9),
          start: _ten,
          end: _nine,
          kind: EventKind.online,
        ),
        throwsA(isA<InvalidTimeRangeException>()),
      );

      verifyNever(
        () => repository.create(
          title: any(named: 'title'),
          date: any(named: 'date'),
          start: any(named: 'start'),
          end: any(named: 'end'),
          kind: any(named: 'kind'),
        ),
      );
    });
  });

  group('UpdateEvent', () {
    test('ตัดช่องว่างแล้วส่งต่อ', () async {
      when(() => repository.update(any())).thenAnswer((_) async {});

      await UpdateEvent(repository)(
        _event(title: '  ชื่อใหม่  ', meetingLink: '  https://a.example  '),
      );

      final saved =
          verify(() => repository.update(captureAny())).captured.single
              as Event;
      expect(saved.title, 'ชื่อใหม่');
      expect(saved.meetingLink, 'https://a.example');
    });

    test('เวลาจบมาก่อนเวลาเริ่ม โยนและไม่แตะ repository', () {
      expect(
        () => UpdateEvent(repository)(_event(start: _ten, end: _nine)),
        throwsA(isA<InvalidTimeRangeException>()),
      );

      verifyNever(() => repository.update(any()));
    });
  });

  group('FindEventConflict', () {
    test('อ่านนัดของวันที่ขอแล้วคืนใบที่ชน', () async {
      final existing = _event(start: _nine, end: _ten);
      when(
        () => repository.watchByDate(DateTime(2026, 6, 9)),
      ).thenAnswer((_) => Stream.value([existing]));

      final hit = await FindEventConflict(repository)(
        date: DateTime(2026, 6, 9),
        busy: (from: const Duration(hours: 9, minutes: 30), to: _ten),
      );

      expect(hit, existing);
    });

    test('เวลาว่าง คืน null', () async {
      when(
        () => repository.watchByDate(DateTime(2026, 6, 9)),
      ).thenAnswer((_) => Stream.value([_event(start: _nine, end: _ten)]));

      final hit = await FindEventConflict(repository)(
        date: DateTime(2026, 6, 9),
        busy: (from: const Duration(hours: 14), to: const Duration(hours: 15)),
      );

      expect(hit, isNull);
    });

    test('ข้ามนัดที่กำลังแก้อยู่', () async {
      when(
        () => repository.watchByDate(DateTime(2026, 6, 9)),
      ).thenAnswer((_) => Stream.value([_event(start: _nine, end: _ten)]));

      final hit = await FindEventConflict(repository)(
        date: DateTime(2026, 6, 9),
        busy: (from: _nine, to: _ten),
        excludeId: 'e1',
      );

      expect(hit, isNull);
    });

    test('ถามวันไหนก็อ่านนัดของวันนั้น ไม่ใช่วันอื่น', () async {
      when(
        () => repository.watchByDate(any()),
      ).thenAnswer((_) => Stream.value(const <Event>[]));

      await FindEventConflict(repository)(
        date: DateTime(2026, 7, 20),
        busy: (from: _nine, to: _ten),
      );

      verify(() => repository.watchByDate(DateTime(2026, 7, 20))).called(1);
    });
  });

  group('เวลาเดินทางติดลบ', () {
    test('CreateEvent โยนและไม่แตะ repository', () {
      expect(
        () => CreateEvent(repository)(
          title: 'พบลูกค้า',
          date: DateTime(2026, 6, 9),
          start: _nine,
          end: _ten,
          kind: EventKind.onsite,
          travelMinutes: -1,
        ),
        throwsA(isA<InvalidTravelMinutesException>()),
      );

      verifyNever(
        () => repository.create(
          title: any(named: 'title'),
          date: any(named: 'date'),
          start: any(named: 'start'),
          end: any(named: 'end'),
          kind: any(named: 'kind'),
        ),
      );
    });

    test('UpdateEvent โยนและไม่แตะ repository', () {
      expect(
        () => UpdateEvent(repository)(
          _event().copyWith(travelMinutes: -5),
        ),
        throwsA(isA<InvalidTravelMinutesException>()),
      );

      verifyNever(() => repository.update(any()));
    });

    test('ศูนย์นาทีผ่านได้ — แค่ไม่ต้องเผื่อเวลาเดินทาง', () async {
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

      await CreateEvent(repository)(
        title: 'พบลูกค้า',
        date: DateTime(2026, 6, 9),
        start: _nine,
        end: _ten,
        kind: EventKind.onsite,
        travelMinutes: 0,
      );

      verify(
        () => repository.create(
          title: 'พบลูกค้า',
          date: DateTime(2026, 6, 9),
          start: _nine,
          end: _ten,
          kind: EventKind.onsite,
          projectId: null,
          meetingLink: '',
          travelMinutes: 0,
        ),
      ).called(1);
    });

    test('ข้อความของ exception บอกจำนวนนาทีที่ผิด', () {
      expect(
        const InvalidTravelMinutesException(-5).toString(),
        contains('-5'),
      );
    });
  });

  test('DeleteEvent ส่ง id ต่อให้ repository', () async {
    when(() => repository.delete(any())).thenAnswer((_) async {});

    await DeleteEvent(repository)('e1');

    verify(() => repository.delete('e1')).called(1);
  });
}
