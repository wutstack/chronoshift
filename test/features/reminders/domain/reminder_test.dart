import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReminderTarget', () {
    test('AgendaTarget แปลงเป็นข้อความแล้วอ่านกลับได้ค่าเดิม', () {
      final target = AgendaTarget(DateTime(2026, 3, 7, 18, 45));

      expect(target.date, DateTime(2026, 3, 7));
      expect(target.encode(), 'agenda:2026-03-07');
      expect(ReminderTarget.decode(target.encode()), target);
      expect(target.toString(), contains('agenda:2026-03-07'));
    });

    test('ข้อความที่อ่านไม่ออกคืน null ไม่ล้ม', () {
      for (final payload in [
        null,
        '',
        'agenda:',
        'agenda:2026-3-7',
        'agenda:2026-02-31',
        'agenda:2026-13-01',
        'today',
        'sub:netflix',
      ]) {
        expect(ReminderTarget.decode(payload), isNull, reason: '$payload');
      }
    });

    test('วันเดียวกันคือปลายทางเดียวกัน', () {
      expect(
        AgendaTarget(DateTime(2026, 12, 6, 9)),
        AgendaTarget(DateTime(2026, 12, 6, 23)),
      );
      expect(
        AgendaTarget(DateTime(2026, 12, 6)).hashCode,
        AgendaTarget(DateTime(2026, 12, 6, 23)).hashCode,
      );
      expect(
        AgendaTarget(DateTime(2026, 12, 6)),
        isNot(AgendaTarget(DateTime(2026, 12, 7))),
      );
    });
  });

  group('reminderId', () {
    test('key เดิมได้ id เดิมเสมอ ค่าคงที่ข้ามรอบการทำงาน', () {
      // ค่าตายตัวจาก FNV-1a — ถ้าเปลี่ยนสูตร แจ้งเตือนที่จัดคิวไว้ก่อน
      // อัปเดตจะค้างซ้อนกับตัวใหม่
      expect(reminderId('event:abc'), reminderId('event:abc'));
      expect(reminderId(''), 0x811c9dc5 & 0x7fffffff);
    });

    test('อยู่ในช่วง int 32 บิตแบบมีเครื่องหมายที่ไม่ติดลบ', () {
      for (final key in [
        'event:1',
        'event:00000000-0000-0000-0000-000000000000',
        'summary:2026-12-06',
        'นัดภาษาไทย',
      ]) {
        final id = reminderId(key);
        expect(id, greaterThanOrEqualTo(0));
        expect(id, lessThanOrEqualTo(0x7fffffff));
      }
    });

    test('key ต่างกันได้ id ต่างกัน', () {
      final ids = {for (var i = 0; i < 1000; i++) reminderId('event:$i')};
      expect(ids, hasLength(1000));
    });
  });

  group('Reminder', () {
    Reminder reminder({String title = 'ก'}) => Reminder(
      key: 'event:1',
      kind: ReminderKind.event,
      fireAt: DateTime(2026, 12, 6, 9),
      title: title,
      body: 'ข',
      target: AgendaTarget(DateTime(2026, 12, 6)),
    );

    test('id มาจาก key', () {
      expect(reminder().id, reminderId('event:1'));
    });

    test('เท่ากันเมื่อทุกช่องเท่ากัน', () {
      expect(reminder(), reminder());
      expect(reminder().hashCode, reminder().hashCode);
      expect(reminder(), isNot(reminder(title: 'ค')));
      expect(reminder().toString(), contains('event:1'));
    });
  });
}
