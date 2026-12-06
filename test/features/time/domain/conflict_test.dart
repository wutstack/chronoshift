import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 8, 23);

Duration at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Event event({
  required String id,
  Duration? start,
  Duration? end,
  EventKind kind = EventKind.online,
  int travelMinutes = 30,
  DateTime? date,
}) => Event(
  id: id,
  title: id,
  date: date ?? DateTime(2026, 8, 24),
  start: start ?? at(9),
  end: end ?? at(10),
  kind: kind,
  travelMinutes: travelMinutes,
  createdAt: _utc,
  updatedAt: _utc,
);

void main() {
  group('busySpan', () {
    test('นัดออนไลน์ไม่ว่างแค่ช่วงนัดจริง', () {
      expect(
        busySpan(
          start: at(9),
          end: at(10),
          kind: EventKind.online,
          travelMinutes: 30,
        ),
        (from: at(9), to: at(10)),
      );
    });

    test('นัดออนไซต์กินเวลาเดินทางก่อนเวลานัดด้วย', () {
      expect(
        busySpan(
          start: at(14),
          end: at(15),
          kind: EventKind.onsite,
          travelMinutes: 45,
        ),
        (from: at(13, 15), to: at(15)),
      );
    });

    test('เวลาเดินทางศูนย์นาที ช่วงไม่ว่างเท่ากับช่วงนัด', () {
      expect(
        busySpan(
          start: at(14),
          end: at(15),
          kind: EventKind.onsite,
          travelMinutes: 0,
        ),
        (from: at(14), to: at(15)),
      );
    });

    test('เวลาเดินทางล้นข้ามเที่ยงคืนเป็นค่าติดลบ ไม่ถูกวนกลับ', () {
      // ถ้าวนกลับเป็น 23:45 ของ "วันนี้" นัดตอนเช้าจะกลายเป็นไม่ว่างตอนดึก
      // แล้วไปชนกับนัดกลางคืนแบบผิด ๆ การแปลงให้คนอ่านเป็นเรื่องของชั้นแสดงผล
      expect(
        busySpan(
          start: at(0, 15),
          end: at(1),
          kind: EventKind.onsite,
          travelMinutes: 30,
        ).from,
        const Duration(minutes: -15),
      );
    });

    test('busy ของ Event ใช้กติกาเดียวกัน', () {
      expect(
        event(id: 'e1', start: at(14), kind: EventKind.onsite).busy.from,
        at(13, 30),
      );
    });
  });

  group('busyOverlaps', () {
    test('ทับกันบางส่วนถือว่าชน', () {
      expect(
        busyOverlaps((from: at(9), to: at(10)), (from: at(9, 30), to: at(11))),
        isTrue,
      );
    });

    test('ต่อกันพอดีไม่ถือว่าชน — จบ 10:00 แล้วเริ่ม 10:00', () {
      expect(
        busyOverlaps((from: at(9), to: at(10)), (from: at(10), to: at(11))),
        isFalse,
      );
      // สลับข้างต้องได้ผลเดียวกัน
      expect(
        busyOverlaps((from: at(10), to: at(11)), (from: at(9), to: at(10))),
        isFalse,
      );
    });

    test('ห่างกันไม่ชน', () {
      expect(
        busyOverlaps((from: at(9), to: at(10)), (from: at(14), to: at(15))),
        isFalse,
      );
    });

    test('ช่วงหนึ่งอยู่ในอีกช่วงทั้งอัน ถือว่าชน', () {
      expect(
        busyOverlaps((from: at(9), to: at(12)), (from: at(10), to: at(11))),
        isTrue,
      );
    });

    test('นัดยาวศูนย์นาทีไม่ชนกับใคร เพราะช่วงว่างเปล่า', () {
      // half-open ของช่วงว่างคือเซตว่าง จะทับอะไรไม่ได้ตามนิยาม
      expect(
        busyOverlaps((from: at(9), to: at(9)), (from: at(9), to: at(10))),
        isFalse,
      );
    });
  });

  group('overlapMinutes', () {
    test('นับเฉพาะช่วงที่ทับกัน', () {
      expect(
        overlapMinutes(
          (from: at(10, 30), to: at(12)),
          (from: at(11, 30), to: at(12, 30)),
        ),
        30,
      );
    });

    test('ช่วงหนึ่งอยู่ในอีกช่วงทั้งอัน ได้ความยาวของช่วงที่สั้นกว่า', () {
      expect(
        overlapMinutes((from: at(9), to: at(12)), (from: at(10), to: at(11))),
        60,
      );
    });

    test('ต่อกันพอดีหรือห่างกันได้ศูนย์', () {
      expect(
        overlapMinutes((from: at(9), to: at(10)), (from: at(10), to: at(11))),
        0,
      );
      expect(
        overlapMinutes((from: at(9), to: at(10)), (from: at(13), to: at(14))),
        0,
      );
    });

    test('นับเวลาเดินทางด้วย เพราะรับช่วงไม่ว่างมา', () {
      final onsite = event(
        id: 'a',
        start: at(10),
        end: at(11),
        kind: EventKind.onsite,
      );
      expect(overlapMinutes((from: at(9), to: at(9, 45)), onsite.busy), 15);
    });
  });

  group('overlapIncludesTravel', () {
    test('เวลานัดจริงทับกันเท่ากับช่วงไม่ว่าง ไม่ต้องบอกเรื่องเวลาเดินทาง', () {
      final other = event(id: 'a', start: at(9), end: at(10));
      expect(
        overlapIncludesTravel(
          start: at(9, 30),
          end: at(10, 30),
          busy: (from: at(9, 30), to: at(10, 30)),
          other: other,
        ),
        isFalse,
      );
    });

    test('ทับเพราะเวลาเดินทางของนัดเดิม', () {
      final other = event(
        id: 'a',
        start: at(10),
        end: at(11),
        kind: EventKind.onsite,
      );
      expect(
        overlapIncludesTravel(
          start: at(9),
          end: at(10),
          busy: (from: at(9), to: at(10)),
          other: other,
        ),
        isTrue,
      );
    });

    test('ทับเพราะเวลาเดินทางของนัดนี้ บางส่วนก็นับ', () {
      final other = event(id: 'a', start: at(8), end: at(9, 15));
      expect(
        overlapIncludesTravel(
          start: at(9),
          end: at(10),
          busy: (from: at(8, 30), to: at(10)),
          other: other,
        ),
        isTrue,
      );
    });
  });

  group('scheduleWindow', () {
    test('วันที่นัดอยู่ในช่วงขั้นต่ำ วาด 08:00–16:00', () {
      expect(
        scheduleWindow([(from: at(10), to: at(11))], atLeast: scheduleMinimum),
        (from: at(8), to: at(16)),
      );
    });

    test('ขยายเป็นเต็มชั่วโมงให้ครอบนัดที่เช้ากว่าหรือดึกกว่า', () {
      expect(
        scheduleWindow([
          (from: at(6, 30), to: at(7)),
          (from: at(17), to: at(18, 15)),
        ], atLeast: scheduleMinimum),
        (from: at(6), to: at(19)),
      );
    });

    test('ไม่มีขั้นต่ำ วาดแค่ชั่วโมงที่ครอบช่วงทั้งหมด', () {
      expect(
        scheduleWindow([
          (from: at(10, 30), to: at(12)),
          (from: at(11, 30), to: at(12, 30)),
        ]),
        (from: at(10), to: at(13)),
      );
    });

    test('ไม่เลยขอบของวัน แม้เวลาเดินทางเริ่มก่อนเที่ยงคืน', () {
      expect(
        scheduleWindow([
          (from: const Duration(minutes: -30), to: at(0, 30)),
          (from: at(23), to: at(23, 59)),
        ]),
        (from: Duration.zero, to: at(24)),
      );
    });

    test('นัดยาวศูนย์นาทีก็ยังได้ช่วงหนึ่งชั่วโมง', () {
      expect(
        scheduleWindow([(from: at(10), to: at(10))]),
        (from: at(10), to: at(11)),
      );
      expect(
        scheduleWindow([(from: at(23, 59), to: at(23, 59))]),
        (from: at(23), to: at(24)),
      );
    });

    test('ไม่มีช่วงอะไรเลยโยน', () {
      expect(() => scheduleWindow(const []), throwsArgumentError);
    });
  });

  group('findConflict', () {
    test('เวลาว่าง คืน null', () {
      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(14), to: at(15)),
          excludeId: null,
          others: [event(id: 'e1')],
        ),
        isNull,
      );
    });

    test('คืนนัดที่ชน', () {
      final existing = event(id: 'e1', start: at(9), end: at(10));

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9, 30), to: at(11)),
          excludeId: null,
          others: [existing],
        ),
        existing,
      );
    });

    test('ทับด้วยเวลาเดินทางอย่างเดียวก็ถือว่าชน', () {
      // นัดออนไซต์ 14:00 ต้องออกเดินทาง 13:30 นัดออนไลน์ที่จบ 13:45
      // ไม่ทับกับตัวนัด แต่ทับกับเวลาเดินทาง
      final onsite = event(
        id: 'e1',
        start: at(14),
        end: at(15),
        kind: EventKind.onsite,
      );

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(13), to: at(13, 45)),
          excludeId: null,
          others: [onsite],
        ),
        onsite,
      );
    });

    test('ข้ามนัดที่กำลังแก้อยู่ ไม่ถือว่าชนกับตัวเอง', () {
      final mine = event(id: 'e1', start: at(9), end: at(10));

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9, 15), to: at(10, 15)),
          excludeId: 'e1',
          others: [mine],
        ),
        isNull,
      );
    });

    test('ยังชนกับนัดใบอื่นได้ ถึงจะข้ามตัวเองแล้ว', () {
      final mine = event(id: 'e1', start: at(9), end: at(10));
      final other = event(id: 'e2', start: at(10, 30), end: at(11, 30));

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9, 15), to: at(11)),
          excludeId: 'e1',
          others: [mine, other],
        ),
        other,
      );
    });

    test('นัดคนละวันไม่ชน ถึงเวลาบนหน้าปัดจะทับกันเป๊ะ', () {
      final tomorrow = event(
        id: 'e1',
        start: at(9),
        end: at(10),
        date: DateTime(2026, 8, 25),
      );

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9), to: at(10)),
          excludeId: null,
          others: [tomorrow],
        ),
        isNull,
      );
    });

    test('รายการคละวัน หยิบเฉพาะใบที่วันตรงกัน', () {
      // ป้อนรายการที่มีทั้งสองวันเข้าไปตรง ๆ กติกาต้องกรองเอง ไม่ใช่พึ่งว่า
      // คนเรียกกรองมาให้ดีแล้ว
      final tomorrow = event(
        id: 'พรุ่งนี้',
        start: at(9),
        end: at(10),
        date: DateTime(2026, 8, 25),
      );
      final todayEvent = event(id: 'วันนี้', start: at(9), end: at(10));

      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9, 30), to: at(11)),
          excludeId: null,
          others: [tomorrow, todayEvent],
        ),
        todayEvent,
      );
    });

    test('เวลาที่ติดมากับวันที่ไม่ทำให้หลุดจากวันของตัวเอง', () {
      final withTime = event(
        id: 'e1',
        start: at(9),
        end: at(10),
        date: DateTime(2026, 8, 24, 22, 15),
      );

      expect(
        findConflict(
          date: DateTime(2026, 8, 24, 3),
          busy: (from: at(9, 30), to: at(11)),
          excludeId: null,
          others: [withTime],
        ),
        withTime,
      );
    });

    test('รายการว่าง คืน null', () {
      expect(
        findConflict(
          date: DateTime(2026, 8, 24),
          busy: (from: at(9), to: at(10)),
          excludeId: null,
          others: const [],
        ),
        isNull,
      );
    });
  });

  group('withConflicts', () {
    test('ติดป้ายให้ทั้งคู่ที่ชนกัน', () {
      final a = event(id: 'a', start: at(14), end: at(15));
      final b = event(id: 'b', start: at(14, 45), end: at(15, 30));

      final result = withConflicts([a, b]);

      expect(result[0].conflictWith, b);
      expect(result[1].conflictWith, a);
    });

    test('นัดที่ไม่ชนกับใครได้ null', () {
      final a = event(id: 'a', start: at(9), end: at(10));
      final b = event(id: 'b', start: at(14), end: at(15));

      expect(withConflicts([a, b]).map((e) => e.conflictWith), [null, null]);
    });

    test('ไม่นับว่าชนกับตัวเอง ถึงจะมีใบเดียวในวัน', () {
      expect(withConflicts([event(id: 'a')]).single.conflictWith, isNull);
    });

    test('รายการคละวัน แต่ละใบชนได้เฉพาะกับใบที่วันเดียวกัน', () {
      final todayA = event(id: 'วันนี้ ก', start: at(14), end: at(15));
      final todayB = event(id: 'วันนี้ ข', start: at(14, 45), end: at(15, 30));
      final tomorrow = event(
        id: 'พรุ่งนี้',
        start: at(14, 30),
        end: at(15),
        date: DateTime(2026, 8, 25),
      );

      final result = withConflicts([todayA, todayB, tomorrow]);

      expect(result[0].conflictWith, todayB);
      expect(result[1].conflictWith, todayA);
      expect(result[2].conflictWith, isNull, reason: 'คนละวันกับอีกสองใบ');
    });

    test('คงลำดับเดิมของรายการไว้', () {
      final events = [
        event(id: 'a', start: at(9)),
        event(id: 'b', start: at(12)),
        event(id: 'c', start: at(14)),
      ];

      expect(withConflicts(events).map((e) => e.event.id), ['a', 'b', 'c']);
    });
  });

  group('conflictPairs', () {
    test('สองนัดที่ทับกันเป็นหนึ่งคู่ พร้อมนาทีที่ทับ', () {
      final a = event(id: 'a', start: at(10, 30), end: at(12));
      final b = event(id: 'b', start: at(11, 30), end: at(12, 30));

      final pairs = conflictPairs([b, a]);

      expect(pairs, hasLength(1));
      expect(pairs.single.first, a, reason: 'นัดที่เริ่มก่อนอยู่หน้า');
      expect(pairs.single.second, b);
      expect(pairs.single.minutes, 30);
      expect(pairs.single.includesTravel, isFalse);
    });

    test('สามนัดซ้อนกันหมดเป็นสามคู่ เรียงตามนัดที่เริ่มก่อน', () {
      final a = event(id: 'a', start: at(9), end: at(12));
      final b = event(id: 'b', start: at(10), end: at(11));
      final c = event(id: 'c', start: at(10, 30), end: at(11, 30));

      final pairs = conflictPairs([c, b, a]);

      expect(
        [for (final p in pairs) '${p.first.id}${p.second.id}:${p.minutes}'],
        ['ab:60', 'ac:60', 'bc:30'],
      );
    });

    test('นัดที่เริ่มพร้อมกันคงลำดับที่ส่งมา ไม่ใช่ลำดับของ id', () {
      // repository เรียงตามเวลาที่สร้าง ลำดับนั้นต้องอยู่ต่อ ไม่ใช่สลับตาม
      // uuid ที่สุ่ม (เจอใน smoke: แถบเตือนขึ้น "Bravo กับ Charlie")
      final a = event(id: 'zz-alpha');
      final b = event(id: 'aa-bravo');
      final c = event(id: 'mm-charlie');

      final pairs = conflictPairs([a, b, c]);

      expect(
        [for (final p in pairs) '${p.first.id}/${p.second.id}'],
        ['zz-alpha/aa-bravo', 'zz-alpha/mm-charlie', 'aa-bravo/mm-charlie'],
      );
      expect(conflictsOf(b, pairs), [a, c]);
      expect(conflictsOf(c, pairs), [a, b]);
    });

    test('ต่อกันพอดีไม่ชน', () {
      expect(
        conflictPairs([
          event(id: 'a', start: at(9), end: at(10)),
          event(id: 'b', start: at(10), end: at(11)),
        ]),
        isEmpty,
      );
    });

    test('เวลาเดินทางทำให้ชน นับนาทีรวมเวลาเดินทางและบอกว่ารวม', () {
      final pairs = conflictPairs([
        event(id: 'a', start: at(9), end: at(10)),
        event(
          id: 'b',
          start: at(10),
          end: at(11),
          kind: EventKind.onsite,
        ),
      ]);

      expect(pairs.single.minutes, 30);
      expect(pairs.single.includesTravel, isTrue);
    });

    test('นัดคนละวันไม่ชน ถึงเวลาบนหน้าปัดจะทับกัน', () {
      expect(
        conflictPairs([
          event(id: 'a'),
          event(id: 'b', date: DateTime(2026, 8, 25)),
        ]),
        isEmpty,
      );
    });
  });

  group('conflictDays', () {
    test('เฉพาะวันที่มีคู่ชน ตัดเวลาออก', () {
      final days = conflictDays([
        event(id: 'a', date: DateTime(2026, 8, 24, 9)),
        event(id: 'b', date: DateTime(2026, 8, 24)),
        event(id: 'c', date: DateTime(2026, 8, 25)),
        event(id: 'd', date: DateTime(2026, 8, 26), start: at(13), end: at(14)),
        event(id: 'e', date: DateTime(2026, 8, 26)),
      ]);

      expect(days, {DateTime(2026, 8, 24)});
    });
  });

  group('conflictsOf', () {
    test('นัดที่ชนกับนัดนี้ทุกใบ ทั้งฝั่งที่เริ่มก่อนและหลัง', () {
      final a = event(id: 'a', start: at(9), end: at(12));
      final b = event(id: 'b', start: at(10), end: at(11));
      final c = event(id: 'c', start: at(10, 30), end: at(11, 30));
      final pairs = conflictPairs([a, b, c]);

      expect(conflictsOf(b, pairs), [a, c]);
      expect(conflictsOf(c, pairs), [a, b]);
      expect(conflictsOf(event(id: 'x'), pairs), isEmpty);
    });
  });
}
