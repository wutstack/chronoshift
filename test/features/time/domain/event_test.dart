import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:flutter_test/flutter_test.dart';

Event event({
  EventKind kind = EventKind.online,
  String meetingLink = '',
}) {
  final now = DateTime.utc(2026, 6, 9);
  return Event(
    id: 'e1',
    title: 'ประชุม',
    date: DateTime(2026, 6, 9),
    start: const Duration(hours: 9),
    end: const Duration(hours: 10),
    kind: kind,
    meetingLink: meetingLink,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('EventKind', () {
    test('ชื่อค่าที่เก็บลงฐานข้อมูลตรงกับ CHECK ของ Supabase', () {
      // เปลี่ยนชื่อค่าคือการ migrate ข้อมูล ไม่ใช่การ rename เฉย ๆ
      expect(EventKind.values.map((k) => k.name), ['online', 'onsite']);
    });

    test('คำที่ผู้ใช้เห็นตาม glossary', () {
      expect(EventKind.online.label, 'ออนไลน์');
      expect(EventKind.onsite.label, 'ออนไซต์');
    });
  });

  group('meetingUri', () {
    test('ลิงก์ http(s) ของนัดออนไลน์ใช้ได้', () {
      expect(
        event(meetingLink: 'https://meet.example.com/standup').meetingUri,
        Uri.parse('https://meet.example.com/standup'),
      );
      expect(
        event(meetingLink: 'http://meet.example.com/a').meetingUri,
        isNotNull,
      );
    });

    test('ตัดช่องว่างหัวท้ายที่ผู้ใช้วางลิงก์มาติด', () {
      expect(
        event(meetingLink: '  https://meet.example.com/a  ').meetingUri,
        Uri.parse('https://meet.example.com/a'),
      );
    });

    test('นัดออนไซต์ไม่มีลิงก์ให้กด ถึงจะมีค่าค้างอยู่ในคอลัมน์', () {
      expect(
        event(
          kind: EventKind.onsite,
          meetingLink: 'https://meet.example.com/a',
        ).meetingUri,
        isNull,
      );
    });

    test('วางมาไม่มี scheme ก็ยังกดได้ — เติม https ให้', () {
      // `meet.google.com/abc-def` เป็นรูปแบบที่คนก็อปมาวางบ่อยที่สุด
      expect(
        event(meetingLink: 'meet.example.com/abc-def').meetingUri,
        Uri.parse('https://meet.example.com/abc-def'),
      );
    });

    test('deep link ของแอปประชุมใช้ได้ ไม่ใช่เฉพาะ http(s)', () {
      // นี่คือวิธีเปิดแอป Zoom/Teams ตรง ๆ ถ้าบล็อกไว้ผู้ใช้จะไม่มีปุ่มให้กด
      for (final link in [
        'zoommtg://zoom.us/join?confno=123',
        'msteams://teams.microsoft.com/l/meetup-join/abc',
      ]) {
        expect(
          event(meetingLink: link).meetingUri,
          Uri.parse(link),
          reason: 'ลิงก์ "$link" ต้องกดได้',
        );
      }
    });

    test('ค่าที่ไม่ใช่ลิงก์ คืน null', () {
      // ปุ่ม "เข้าประชุม" ต้องไม่โผล่มาให้กดแล้วเงียบ
      // `javascript:` `file:` `data:` ตกไปเองเพราะไม่มีโฮสต์
      for (final bad in [
        '',
        '   ',
        'ห้องประชุมชั้น 3',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:text/html,<h1>hi</h1>',
        'https://', // ไม่มี host
      ]) {
        expect(
          event(meetingLink: bad).meetingUri,
          isNull,
          reason: 'ลิงก์ "$bad" ต้องใช้ไม่ได้',
        );
      }
    });
  });
}
