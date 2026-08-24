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
  int travelMinutes = 30,
}) => Event(
  id: id,
  title: title,
  projectId: projectId,
  date: _today,
  start: start,
  end: end,
  kind: kind,
  meetingLink: meetingLink,
  travelMinutes: travelMinutes,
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

  group('แถบเวลาเดินทาง', () {
    testWidgets('นัดออนไซต์มีแถบบอกช่วงเวลาที่ต้องออกเดินทาง', (tester) async {
      await pump(
        tester,
        events: [
          _event(
            kind: EventKind.onsite,
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
        ],
      );

      expect(find.text('เวลาเดินทาง 30 นาที'), findsOneWidget);
      expect(find.text('13:30–14:00'), findsOneWidget);
    });

    testWidgets('เวลาเดินทางที่ตั้งเองสะท้อนทั้งจำนวนนาทีและช่วงเวลา', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            kind: EventKind.onsite,
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
            travelMinutes: 45,
          ),
        ],
      );

      expect(find.text('เวลาเดินทาง 45 นาที'), findsOneWidget);
      expect(find.text('13:15–14:00'), findsOneWidget);
    });

    testWidgets('เวลาเดินทางศูนย์นาที ไม่ต้องมีแถบ', (tester) async {
      // "เวลาเดินทาง 0 นาที · 09:00–09:00" ไม่ได้บอกอะไรผู้ใช้เลย
      await pump(
        tester,
        events: [_event(kind: EventKind.onsite, travelMinutes: 0)],
      );

      expect(find.textContaining('เวลาเดินทาง'), findsNothing);
      expect(find.text('สแตนด์อัพทีม'), findsOneWidget, reason: 'การ์ดยังอยู่');
    });

    testWidgets('นัดออนไลน์ไม่มีแถบเวลาเดินทาง', (tester) async {
      await pump(tester, events: [_event()]);

      expect(find.textContaining('เวลาเดินทาง'), findsNothing);
    });

    testWidgets('เวลาเดินทางล้นข้ามเที่ยงคืน แสดงเป็นเวลาปลายวัน', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            kind: EventKind.onsite,
            start: const Duration(minutes: 15),
            end: const Duration(hours: 1),
          ),
        ],
      );

      expect(find.text('23:45–00:15'), findsOneWidget);
    });
  });

  group('นัดที่ชนกัน', () {
    testWidgets('การ์ดบอกด้วยข้อความว่าชนกับนัดไหน ไม่ใช่แค่สี', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            title: 'พบลูกค้า',
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
          _event(
            id: 'e2',
            title: 'รีวิวดีไซน์',
            start: const Duration(hours: 14, minutes: 45),
            end: const Duration(hours: 15, minutes: 30),
          ),
        ],
      );

      expect(find.text('ชนกับ "รีวิวดีไซน์"'), findsOneWidget);
      expect(find.text('ชนกับ "พบลูกค้า"'), findsOneWidget);
      // ไอคอนเตือนอยู่ทั้งในชิปเวลาและหน้าข้อความ ของสองการ์ด = 4 ตัว
      expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(4));
    });

    testWidgets('นัดที่ไม่ชนไม่มีข้อความเตือนและยังใช้ไอคอนนาฬิกา', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(start: const Duration(hours: 9)),
          _event(
            id: 'e2',
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
        ],
      );

      expect(find.textContaining('ชนกับ'), findsNothing);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
      expect(find.byIcon(Icons.schedule_rounded), findsNWidgets(2));
    });

    testWidgets('ชนเพราะเวลาเดินทางอย่างเดียวก็ยังขึ้นคำเตือน', (tester) async {
      // นัดออนไซต์ 14:00 ต้องออก 13:30 ส่วนนัดออนไลน์จบ 13:45 ตัวนัดไม่ทับกัน
      await pump(
        tester,
        events: [
          _event(
            title: 'คุยสเปกแอป',
            start: const Duration(hours: 13),
            end: const Duration(hours: 13, minutes: 45),
          ),
          _event(
            id: 'e2',
            title: 'พบลูกค้า',
            kind: EventKind.onsite,
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
        ],
      );

      expect(find.text('ชนกับ "พบลูกค้า"'), findsOneWidget);
      expect(find.text('ชนกับ "คุยสเปกแอป"'), findsOneWidget);
    });

    testWidgets('นัดที่ต่อกันพอดีไม่ถือว่าชน', (tester) async {
      await pump(
        tester,
        events: [
          _event(
            start: const Duration(hours: 11),
            end: const Duration(hours: 12),
          ),
          _event(
            id: 'e2',
            start: const Duration(hours: 12),
            end: const Duration(hours: 13),
          ),
        ],
      );

      expect(find.textContaining('ชนกับ'), findsNothing);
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
