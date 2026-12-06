// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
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
          reminderMinutes: any(named: 'reminderMinutes'),
          alarm: any(named: 'alarm'),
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
          reminderMinutes: 15,
          alarm: false,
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
          reminderMinutes: any(named: 'reminderMinutes'),
          alarm: any(named: 'alarm'),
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
          reminderMinutes: 15,
          alarm: false,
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

  group('ช่องเตือนของนัด', () {
    void stubCreate() {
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
          reminderMinutes: any(named: 'reminderMinutes'),
          alarm: any(named: 'alarm'),
        ),
      ).thenAnswer((_) async => _event());
    }

    test('CreateEvent ส่งนาทีเตือนและการปลุกต่อ รวมไม่เตือน (null)', () async {
      stubCreate();

      await CreateEvent(repository)(
        title: 'สอบ',
        date: DateTime(2026, 6, 9),
        start: _nine,
        end: _ten,
        kind: EventKind.online,
        reminderMinutes: null,
        alarm: true,
      );

      verify(
        () => repository.create(
          title: 'สอบ',
          date: DateTime(2026, 6, 9),
          start: _nine,
          end: _ten,
          kind: EventKind.online,
          projectId: null,
          meetingLink: '',
          travelMinutes: defaultTravelMinutes,
          reminderMinutes: null,
          alarm: true,
        ),
      ).called(1);
    });

    test('CreateEvent นาทีเตือนนอกช่วง โยนและไม่แตะ repository', () {
      stubCreate();

      expect(
        () => CreateEvent(repository)(
          title: 'สอบ',
          date: DateTime(2026, 6, 9),
          start: _nine,
          end: _ten,
          kind: EventKind.online,
          reminderMinutes: 0,
        ),
        throwsA(isA<InvalidReminderMinutesException>()),
      );

      verifyNever(
        () => repository.create(
          title: any(named: 'title'),
          date: any(named: 'date'),
          start: any(named: 'start'),
          end: any(named: 'end'),
          kind: any(named: 'kind'),
          projectId: any(named: 'projectId'),
          meetingLink: any(named: 'meetingLink'),
          travelMinutes: any(named: 'travelMinutes'),
          reminderMinutes: any(named: 'reminderMinutes'),
          alarm: any(named: 'alarm'),
        ),
      );
    });

    test('UpdateEvent ส่งช่องเตือนที่แก้แล้วต่อ ไม่ทำค่าหาย', () async {
      when(() => repository.update(any())).thenAnswer((_) async {});

      await UpdateEvent(repository)(
        _event().copyWith(reminderMinutes: 60, alarm: true),
      );

      final saved =
          verify(() => repository.update(captureAny())).captured.single
              as Event;
      expect(saved.reminderMinutes, 60);
      expect(saved.alarm, isTrue);
    });

    test('UpdateEvent นาทีเตือนเกินหนึ่งวัน โยนและไม่แตะ repository', () {
      expect(
        () => UpdateEvent(repository)(_event().copyWith(reminderMinutes: 1441)),
        throwsA(isA<InvalidReminderMinutesException>()),
      );

      verifyNever(() => repository.update(any()));
    });
  });
}
