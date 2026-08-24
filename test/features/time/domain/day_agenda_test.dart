import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/time/domain/day_agenda.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 6, 9);

Task task(
  String title, {
  DateTime? start,
  DateTime? end,
  bool done = false,
}) => Task(
  id: title,
  title: title,
  done: done,
  startDate: start,
  endDate: end,
  createdAt: _now,
  updatedAt: _now,
);

DateTime day(int d) => DateTime(2026, 6, d);

void main() {
  group('tasksOnDate', () {
    test('งานที่ช่วงวันที่คร่อมวันที่ที่เลือกอยู่ ขึ้น', () {
      final result = tasksOnDate(
        tasks: [task('คร่อม', start: day(8), end: day(12))],
        date: day(10),
      );

      expect(result.map((e) => e.task.title), ['คร่อม']);
      expect(result.single.due, isFalse);
      expect(result.single.label, 'ช่วงทำงาน');
    });

    test('วันจบตรงกับวันที่เลือก = ครบกำหนด', () {
      final result = tasksOnDate(
        tasks: [task('ส่งงาน', start: day(8), end: day(10))],
        date: day(10),
      );

      expect(result.single.due, isTrue);
      expect(result.single.label, 'ครบกำหนด');
    });

    test('วันเริ่มตรงกับวันที่เลือกแต่ยังไม่จบ ยังเป็นช่วงทำงาน', () {
      final result = tasksOnDate(
        tasks: [task('เริ่มวันนี้', start: day(10), end: day(14))],
        date: day(10),
      );

      expect(result.single.due, isFalse);
    });

    test('งานวันเดียวเป็นทั้งวันเริ่มและวันครบกำหนด', () {
      final result = tasksOnDate(
        tasks: [task('วันเดียว', start: day(10), end: day(10))],
        date: day(10),
      );

      expect(result.single.due, isTrue);
    });

    test('งานนอกช่วงไม่ขึ้น ทั้งก่อนและหลัง', () {
      final tasks = [
        task('จบไปแล้ว', start: day(1), end: day(9)),
        task('ยังไม่เริ่ม', start: day(11), end: day(20)),
      ];

      expect(tasksOnDate(tasks: tasks, date: day(10)), isEmpty);
    });

    test('งานที่ติ๊กเสร็จแล้วไม่ขึ้น ถึงจะยังอยู่ในช่วง', () {
      // มุมมองนี้ตอบว่า "วันนี้ต้องทำอะไร" ของที่ปิดไปแล้วไม่ใช่คำตอบ
      final result = tasksOnDate(
        tasks: [task('ปิดแล้ว', start: day(8), end: day(12), done: true)],
        date: day(10),
      );

      expect(result, isEmpty);
    });

    test('งานที่มีวันที่ข้างเดียว ใช้ข้างที่มีแทนอีกข้าง', () {
      final onlyEnd = tasksOnDate(
        tasks: [task('มีแต่วันจบ', end: day(10))],
        date: day(10),
      );
      final onlyStart = tasksOnDate(
        tasks: [task('มีแต่วันเริ่ม', start: day(10))],
        date: day(10),
      );

      expect(onlyEnd.single.due, isTrue);
      expect(onlyStart.single.due, isTrue);
      // วันอื่นต้องไม่เห็น เพราะช่วงยุบเหลือวันเดียว ไม่ใช่เปิดปลาย
      expect(
        tasksOnDate(
          tasks: [task('มีแต่วันเริ่ม', start: day(10))],
          date: day(11),
        ),
        isEmpty,
      );
    });

    test('งานที่ไม่มีวันที่เลยไม่ขึ้น เพราะไม่ได้อยู่บนปฏิทินวันไหน', () {
      expect(tasksOnDate(tasks: [task('ลอย')], date: day(10)), isEmpty);
    });

    test('เวลาที่ติดมากับวันที่ไม่ทำให้งานหลุดจากวันนั้น', () {
      // ถ้าเทียบกันทั้งก้อนโดยไม่ตัดเวลาออก งานที่บันทึกไว้ตอนบ่ายจะไม่ขึ้นใน
      // วันของตัวเอง เพราะ 09/06 13:00 มาหลัง 09/06 00:00
      final result = tasksOnDate(
        tasks: [
          task(
            'มีเวลาติดมา',
            start: DateTime(2026, 6, 10, 13, 30),
            end: DateTime(2026, 6, 10, 18),
          ),
        ],
        date: DateTime(2026, 6, 10, 8),
      );

      expect(result.single.due, isTrue);
    });

    test('เรียงตามวันเริ่มด้วยกติกาเดียวกับใน Space', () {
      final result = tasksOnDate(
        tasks: [
          task('เริ่มทีหลัง', start: day(10), end: day(12)),
          task('เริ่มก่อน', start: day(8), end: day(12)),
        ],
        date: day(10),
      );

      expect(result.map((e) => e.task.title), ['เริ่มก่อน', 'เริ่มทีหลัง']);
    });
  });
}
