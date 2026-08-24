import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// "วันนี้" ที่ตรึงไว้ เทสต์จะได้ไม่เปลี่ยนผลตามวันที่รัน
final _today = DateTime(2026, 8, 24);
final _utc = DateTime.utc(2026, 8, 23);

Project _project({
  String id = 'p1',
  String name = 'รีแบรนด์เว็บไซต์',
  String color = 'purple',
}) => Project(
  id: id,
  name: name,
  color: color,
  createdAt: _utc,
  updatedAt: _utc,
);

Task _task({
  String title = 'ออกแบบหน้าแรก',
  String? projectId,
  DateTime? startDate,
  DateTime? endDate,
  bool done = false,
}) => Task(
  id: title,
  title: title,
  done: done,
  projectId: projectId,
  startDate: startDate,
  endDate: endDate,
  createdAt: _utc,
  updatedAt: _utc,
);

Event _event({
  String id = 'e1',
  String title = 'สแตนด์อัพทีม',
  String? projectId,
  Duration start = const Duration(hours: 9, minutes: 30),
  Duration end = const Duration(hours: 10),
  EventKind kind = EventKind.online,
  String meetingLink = '',
}) => Event(
  id: id,
  title: title,
  projectId: projectId,
  date: _today,
  start: start,
  end: end,
  kind: kind,
  meetingLink: meetingLink,
  createdAt: _utc,
  updatedAt: _utc,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  // สิ่งที่เทสต์แต่ละตัวจับได้จากการกดปุ่มบนจอ
  late List<int> shifts;
  late List<DateTime> selected;
  late List<Task> openedTasks;
  late List<Event> openedEvents;
  late List<Uri> joined;

  setUp(() {
    shifts = [];
    selected = [];
    openedTasks = [];
    openedEvents = [];
    joined = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Project> projects = const [],
    List<Task> tasks = const [],
    List<Event>? events = const [],
    DateTime? date,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(
        body: DayView(
          projects: projects,
          tasks: tasks,
          events: events,
          date: date ?? _today,
          today: _today,
          onShiftDate: shifts.add,
          onSelectDate: selected.add,
          onOpenTask: openedTasks.add,
          onOpenEvent: openedEvents.add,
          onJoinMeeting: joined.add,
        ),
      ),
    ),
  );

  group('หัววันที่', () {
    testWidgets('วันนี้ขึ้นคำว่า "วันนี้" พร้อมวันที่เต็มเป็น พ.ศ.', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('วันนี้'), findsOneWidget);
      expect(find.text('24 ส.ค. 2569'), findsOneWidget);
    });

    testWidgets('วันอื่นขึ้นชื่อวันในสัปดาห์แทน', (tester) async {
      await pump(tester, date: DateTime(2026, 8, 26));

      expect(find.text('วันนี้'), findsNothing);
      expect(find.text('วันพุธ'), findsOneWidget);
      expect(find.text('26 ส.ค. 2569'), findsOneWidget);
    });

    testWidgets('ปุ่มลูกศรเลื่อนวันไปหน้าและหลัง', (tester) async {
      await pump(tester);

      await tester.tap(find.bySemanticsLabel('วันถัดไป'));
      await tester.tap(find.bySemanticsLabel('วันก่อนหน้า'));
      await tester.pump();

      expect(shifts, [1, -1]);
    });
  });

  group('ปุ่มกลับมาวันนี้', () {
    testWidgets('ไม่โผล่ตอนอยู่วันนี้', (tester) async {
      await pump(tester);

      expect(find.text('กลับมาวันนี้'), findsNothing);
    });

    testWidgets('โผล่ตอนอยู่วันอื่น และกดแล้วสั่งกลับวันนี้', (tester) async {
      await pump(tester, date: DateTime(2026, 8, 26));

      await tester.tap(find.text('กลับมาวันนี้'));
      await tester.pump();

      expect(selected, [_today]);
    });

    testWidgets('เวลาที่ติดมากับ "วันนี้" ไม่ทำให้ปุ่มโผล่ค้าง', (
      tester,
    ) async {
      // ถ้าเทียบ date กับ today ทั้งก้อนโดยไม่ตัดเวลา ปุ่มจะขึ้นทั้งวัน
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          locale: const Locale('th'),
          home: Scaffold(
            body: DayView(
              projects: const [],
              tasks: const [],
              events: const [],
              date: _today,
              today: DateTime(2026, 8, 24, 14, 30),
              onShiftDate: shifts.add,
              onSelectDate: selected.add,
              onOpenTask: openedTasks.add,
              onOpenEvent: openedEvents.add,
              onJoinMeeting: joined.add,
            ),
          ),
        ),
      );

      expect(find.text('วันนี้'), findsOneWidget);
      expect(find.text('กลับมาวันนี้'), findsNothing);
    });
  });

  group('งานที่กำลังทำ', () {
    testWidgets('ไม่มีงานคร่อมวันนี้ หัวข้อ "กำลังทำในวันนี้" ก็ไม่ขึ้น', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('กำลังทำในวันนี้'), findsNothing);
    });

    testWidgets('งานกลางช่วงได้ป้าย "ช่วงทำงาน" งานวันจบได้ "ครบกำหนด"', (
      tester,
    ) async {
      await pump(
        tester,
        projects: [_project()],
        tasks: [
          _task(
            title: 'กลางช่วง',
            projectId: 'p1',
            startDate: DateTime(2026, 8, 20),
            endDate: DateTime(2026, 8, 30),
          ),
          _task(
            title: 'วันสุดท้าย',
            projectId: 'p1',
            startDate: DateTime(2026, 8, 20),
            endDate: _today,
          ),
        ],
      );

      expect(find.text('กำลังทำในวันนี้'), findsOneWidget);
      expect(find.text('ช่วงทำงาน'), findsOneWidget);
      expect(find.text('ครบกำหนด'), findsOneWidget);
    });

    testWidgets('งานในกล่องเข้าขึ้นชื่อกลุ่มว่ากล่องเข้า', (tester) async {
      await pump(
        tester,
        tasks: [_task(title: 'งานลอย', startDate: _today)],
      );

      expect(find.text('กล่องเข้า'), findsOneWidget);
    });

    testWidgets('แตะงานแล้วส่งงานนั้นกลับไปให้หน้าจัดการ', (tester) async {
      await pump(
        tester,
        projects: [_project()],
        tasks: [_task(projectId: 'p1', startDate: _today)],
      );

      await tester.tap(find.text('ออกแบบหน้าแรก'));
      await tester.pump();

      expect(openedTasks.single.projectId, 'p1');
    });
  });

  group('รายการนัดหมาย', () {
    testWidgets('วันที่ไม่มีนัด ขึ้น empty state', (tester) async {
      await pump(tester);

      expect(find.text('นัดหมาย'), findsOneWidget);
      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsOneWidget);
    });

    testWidgets('ยังไม่ได้ข้อมูลมา ยังไม่ขึ้นว่าไม่มีนัด', (tester) async {
      // ถ้าไม่แยก null กับรายการว่าง จอจะขึ้น "ไม่มีนัดหมาย" แวบหนึ่งทุกครั้ง
      // ที่เปลี่ยนวัน แล้วนัดจึงโผล่ตามมา
      await pump(tester, events: null);

      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsNothing);
    });

    testWidgets('การ์ดนัดขึ้นชื่อ ช่วงเวลา โปรเจกต์ และประเภทเป็นคำ', (
      tester,
    ) async {
      await pump(
        tester,
        projects: [_project(name: 'สุขภาพ')],
        events: [_event(projectId: 'p1')],
      );

      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      expect(find.text('09:30–10:00'), findsOneWidget);
      expect(find.text('สุขภาพ · ออนไลน์'), findsOneWidget);
    });

    testWidgets('นัดที่ไม่สังกัดโปรเจกต์ขึ้นเป็นกล่องเข้า', (tester) async {
      await pump(tester, events: [_event(kind: EventKind.onsite)]);

      expect(find.text('กล่องเข้า · ออนไซต์'), findsOneWidget);
    });

    testWidgets('แตะการ์ดแล้วส่งนัดนั้นกลับไปให้เปิดฟอร์มแก้ไข', (
      tester,
    ) async {
      await pump(tester, events: [_event()]);

      await tester.tap(find.text('สแตนด์อัพทีม'));
      await tester.pump();

      expect(openedEvents.single.id, 'e1');
    });
  });

  group('ปุ่มเข้าประชุม', () {
    testWidgets('นัดออนไลน์ที่มีลิงก์ใช้ได้ กดแล้วส่งลิงก์ออกไปเปิด', (
      tester,
    ) async {
      await pump(
        tester,
        events: [_event(meetingLink: 'https://meet.example.com/standup')],
      );

      await tester.tap(find.text('เข้าประชุม'));
      await tester.pump();

      expect(joined, [Uri.parse('https://meet.example.com/standup')]);
      expect(
        openedEvents,
        isEmpty,
        reason: 'กดปุ่มในการ์ดต้องไม่เปิดฟอร์มแก้ไขที่อยู่ข้างหลังไปด้วย',
      );
    });

    testWidgets('นัดออนไลน์ที่ไม่มีลิงก์ ไม่มีปุ่มให้กด', (tester) async {
      await pump(tester, events: [_event()]);

      expect(find.text('เข้าประชุม'), findsNothing);
    });

    testWidgets('ลิงก์ที่เปิดไม่ได้ ไม่มีปุ่มให้กดแล้วเงียบ', (tester) async {
      await pump(tester, events: [_event(meetingLink: 'ห้องประชุมชั้น 3')]);

      expect(find.text('เข้าประชุม'), findsNothing);
    });

    testWidgets('นัดออนไซต์ไม่มีปุ่มเข้าประชุม ถึงจะมีลิงก์ค้างอยู่', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            kind: EventKind.onsite,
            meetingLink: 'https://meet.example.com/a',
          ),
        ],
      );

      expect(find.text('เข้าประชุม'), findsNothing);
    });
  });
}
