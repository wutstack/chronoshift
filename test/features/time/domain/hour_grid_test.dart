import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/hour_grid.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 8, 23);

Duration at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Event event({
  required String id,
  required Duration start,
  required Duration end,
  EventKind kind = EventKind.online,
  int travelMinutes = 30,
}) => Event(
  id: id,
  title: id,
  date: DateTime(2026, 12, 4),
  start: start,
  end: end,
  kind: kind,
  travelMinutes: travelMinutes,
  createdAt: _utc,
  updatedAt: _utc,
);

/// ความสูงขั้นต่ำ 44px บนตาราง 72px ต่อชั่วโมง ≈ 36.7 นาที
const _minBlock = Duration(seconds: 2200);

/// "id:คอลัมน์/จำนวนคอลัมน์" อ่านง่ายกว่าเทียบ record ทั้งก้อน
List<String> layout(List<Event> events) => [
  for (final p in placeOnGrid(events, minBlock: _minBlock))
    '${p.event.id}:${p.column}/${p.columns}',
];

void main() {
  group('placeOnGrid', () {
    test('นัดที่ไม่ทับใครได้เต็มความกว้าง', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(10)),
          event(id: 'b', start: at(13), end: at(14)),
        ]),
        ['a:0/1', 'b:0/1'],
      );
    });

    test('สองนัดที่ทับกันวางคู่กัน', () {
      expect(
        layout([
          event(id: 'a', start: at(10, 30), end: at(12)),
          event(id: 'b', start: at(11, 30), end: at(12, 30)),
        ]),
        ['a:0/2', 'b:1/2'],
      );
    });

    test('สามนัดซ้อนกันได้สามคอลัมน์', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(12)),
          event(id: 'b', start: at(10), end: at(11)),
          event(id: 'c', start: at(10, 30), end: at(11, 30)),
        ]),
        ['a:0/3', 'b:1/3', 'c:2/3'],
      );
    });

    test('ต่อกันพอดีอยู่คอลัมน์เดียวกันเต็มความกว้าง', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(10)),
          event(id: 'b', start: at(10), end: at(11)),
        ]),
        ['a:0/1', 'b:0/1'],
      );
    });

    test('คอลัมน์ที่ว่างแล้วถูกใช้ซ้ำในกลุ่มเดียวกัน', () {
      // a ยาวทั้งเช้า b กับ c ต่อกันข้าง ๆ a จึงใช้สองคอลัมน์ ไม่ใช่สาม
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(12)),
          event(id: 'b', start: at(9), end: at(10)),
          event(id: 'c', start: at(10), end: at(11)),
        ]),
        ['a:0/2', 'b:1/2', 'c:1/2'],
      );
    });

    test('Travel block ทำให้ชน นัดถัดไปจึงวางคู่กัน', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(10)),
          event(
            id: 'b',
            start: at(10),
            end: at(11),
            kind: EventKind.onsite,
          ),
        ]),
        ['a:0/2', 'b:1/2'],
      );
    });

    test('นัดออนไลน์ไม่มี Travel block ถึงจะมีเวลาเดินทางค้างอยู่', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(10)),
          // เวลาเดินทางตั้งต้น 30 นาทีค้างอยู่ แต่นัดออนไลน์ไม่เดินทาง
          event(id: 'b', start: at(10), end: at(11)),
        ]),
        ['a:0/1', 'b:0/1'],
      );
    });

    test('บล็อกสั้นที่ถูกยืดเป็นความสูงขั้นต่ำ ทับนัดถัดไปบนจอจึงวางคู่', () {
      // 09:00–09:10 ไม่ได้ชนกับ 09:20 จริง แต่บล็อกสูงถึง ~09:37 บนจอ
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(9, 10)),
          event(id: 'b', start: at(9, 20), end: at(10)),
        ]),
        ['a:0/2', 'b:1/2'],
      );
    });

    test('กลุ่มที่ทับกันจบแล้ว นัดถัดไปกลับมากว้างเต็ม', () {
      expect(
        layout([
          event(id: 'a', start: at(9), end: at(10)),
          event(id: 'b', start: at(9, 30), end: at(10, 30)),
          event(id: 'c', start: at(11), end: at(12)),
        ]),
        ['a:0/2', 'b:1/2', 'c:0/1'],
      );
    });

    test('ผลเรียงตามเวลาเริ่มของนัด ไม่ใช่ตามเวลาออกเดินทาง', () {
      // b ออกเดินทาง 09:15 ก่อน a เริ่ม 09:30 แต่นัดจริงเริ่ม 09:45
      final placed = placeOnGrid([
        event(
          id: 'b',
          start: at(9, 45),
          end: at(10, 30),
          kind: EventKind.onsite,
        ),
        event(id: 'a', start: at(9, 30), end: at(10)),
      ], minBlock: _minBlock);

      expect([for (final p in placed) p.event.id], ['a', 'b']);
    });

    test('ช่วงที่วาดรวมเวลาเดินทางและความสูงขั้นต่ำ', () {
      final placed = placeOnGrid([
        event(
          id: 'a',
          start: at(10),
          end: at(10, 10),
          kind: EventKind.onsite,
          travelMinutes: 45,
        ),
      ], minBlock: _minBlock);

      expect(placed.single.drawn.from, at(9, 15));
      expect(placed.single.drawn.to, at(10) + _minBlock);
    });

    test('ไม่มีนัดได้รายการว่าง', () {
      expect(placeOnGrid(const [], minBlock: _minBlock), isEmpty);
    });
  });

  group('hourGridWindow', () {
    test('วันว่างหรือนัดในเวลาทำงานวาด 08:00–18:00', () {
      expect(hourGridWindow(const [], minBlock: _minBlock), hourGridMinimum);
      expect(
        hourGridWindow([
          event(id: 'a', start: at(9), end: at(10)),
        ], minBlock: _minBlock),
        (from: at(8), to: at(18)),
      );
    });

    test('นัดเช้ากว่าเริ่มที่ชั่วโมงของช่วงไม่ว่างแรก รวมเวลาเดินทาง', () {
      expect(
        hourGridWindow([
          event(
            id: 'a',
            start: at(7, 30),
            end: at(8, 30),
            kind: EventKind.onsite,
            travelMinutes: 45,
          ),
        ], minBlock: _minBlock).from,
        at(6),
      );
    });

    test('นัดดึกกว่าจบที่ชั่วโมงถัดจากนัดสุดท้าย', () {
      expect(
        hourGridWindow([
          event(id: 'a', start: at(19), end: at(20, 15)),
        ], minBlock: _minBlock).to,
        at(21),
      );
    });

    test('บล็อกสั้นปลายวันที่ถูกยืด ขยายตารางให้พอวาดแต่ไม่เลยเที่ยงคืน', () {
      expect(
        hourGridWindow([
          event(id: 'a', start: at(17, 50), end: at(18)),
        ], minBlock: _minBlock).to,
        at(19),
      );
      expect(
        hourGridWindow([
          event(id: 'a', start: at(23, 40), end: at(23, 59)),
        ], minBlock: _minBlock).to,
        at(24),
      );
    });
  });
}
