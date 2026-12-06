import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/segment_toggle.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/hour_grid.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/date_picker_helpers.dart';

/// "วันนี้" ที่ตรึงไว้ เทสต์จะได้ไม่เปลี่ยนผลตามวันที่รัน (วันจันทร์)
final _today = DateTime(2026, 8, 24);
final _utc = DateTime.utc(2026, 8, 23);

Project _project({
  String id = 'p1',
  String name = 'รีแบรนด์เว็บไซต์',
  String color = 'purple',
}) =>
    Project(id: id, name: name, color: color, createdAt: _utc, updatedAt: _utc);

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
  DateTime? date,
}) => Event(
  id: id,
  title: title,
  projectId: projectId,
  date: date ?? _today,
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
    List<Event>? weekEvents,
    DateTime? date,
    DateTime? now,
    DayViewSection section = DayViewSection.all,
    VoidCallback? onAddEvent,
    VoidCallback? onAddTask,
    double textScale = 1,
    bool reduceMotion = false,
    ThemeData? theme,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: theme ?? buildLightTheme(),
      locale: const Locale('th'),
      // ต้องมีชุดเดียวกับใน app.dart ไม่งั้นเปิดปฏิทินในเทสต์ไม่ได้
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('th')],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: DayView(
          projects: projects,
          tasks: tasks,
          events: events,
          weekEvents: weekEvents,
          date: date ?? _today,
          now: now ?? _today,
          section: section,
          onShiftDate: shifts.add,
          onSelectDate: selected.add,
          onOpenTask: openedTasks.add,
          onOpenEvent: openedEvents.add,
          onJoinMeeting: joined.add,
          onAddEvent: onAddEvent,
          onAddTask: onAddTask,
        ),
      ),
    ),
  );

  /// จอสูงพอให้ตารางทั้งวันอยู่ในจอ แตะบล็อกบ่ายได้
  void tall(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 1600);
    addTearDown(tester.view.reset);
  }

  /// บล็อกของนัดที่ชื่อ [title] (ตัว Material ที่เป็นพื้นสีของบล็อก)
  Finder block(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byWidgetPredicate(
      (widget) => widget is Material && widget.shape is RoundedRectangleBorder,
    ),
  );

  /// คำอ่านของบล็อกนัดที่ขึ้นต้นด้วย [title]
  Finder blockLabel(String title) =>
      find.bySemanticsLabel(RegExp('^${RegExp.escape(title)}, '));

  /// ช่องวันในแถบสัปดาห์ หาจากคำอ่าน เช่น "วันพุธที่ 26 สิงหาคม 2569"
  Finder dayCell(String spoken) => find.descendant(
    of: find.byType(WeekStrip),
    matching: find.bySemanticsLabel(RegExp('^$spoken')),
  );

  group('กล่องว่าง', () {
    testWidgets('มุมมองงานไม่มีงาน บอกว่าว่างแทนจอโล่ง และกดเพิ่มงานได้', (
      tester,
    ) async {
      var added = 0;
      await pump(
        tester,
        section: DayViewSection.tasks,
        onAddTask: () => added++,
      );

      expect(find.text('ไม่มีงานที่ต้องทำในวันนี้'), findsOneWidget);

      await tester.tap(find.text('เพิ่มงาน'));
      await tester.pump();

      expect(added, 1);
    });

    testWidgets('กดเพิ่มนัดหมายจากกล่องว่างของนัดได้', (tester) async {
      var added = 0;
      await pump(tester, onAddEvent: () => added++);

      await tester.tap(find.text('เพิ่มนัดหมาย'));
      await tester.pump();

      expect(added, 1);
    });

    testWidgets('ไม่ส่งทางลัดมา กล่องว่างก็ไม่มีปุ่มให้กดแล้วเงียบ', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsOneWidget);
      expect(find.text('เพิ่มนัดหมาย'), findsNothing);
      expect(
        find.byType(HourGrid),
        findsNothing,
        reason: 'ว่างทั้งวันไม่มีตาราง',
      );
    });

    testWidgets('วันอื่นไม่เรียกว่า "วันนี้"', (tester) async {
      final other = DateTime(2026, 8, 26);

      await pump(tester, date: other);
      expect(find.text('ไม่มีนัดหมายในวันที่เลือก'), findsOneWidget);
      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsNothing);

      await pump(tester, date: other, section: DayViewSection.tasks);
      expect(find.text('ไม่มีงานที่ต้องทำในวันที่เลือก'), findsOneWidget);

      await pump(
        tester,
        date: other,
        tasks: [_task(startDate: other)],
      );
      expect(find.text('กำลังทำในวันที่เลือก'), findsOneWidget);
      expect(find.text('กำลังทำในวันนี้'), findsNothing);
    });
  });

  group('หัวหมวดและแถบเตือนนัดชน', () {
    final clashing = [
      _event(
        title: 'พบลูกค้า',
        start: const Duration(hours: 10, minutes: 30),
        end: const Duration(hours: 12),
      ),
      _event(
        id: 'e2',
        title: 'กินข้าวกับทีม',
        start: const Duration(hours: 11, minutes: 30),
        end: const Duration(hours: 12, minutes: 30),
      ),
      _event(
        id: 'e3',
        title: 'นัดเช้า',
        start: const Duration(hours: 8),
        end: const Duration(hours: 9),
      ),
    ];

    testWidgets('บอกจำนวนนัด จำนวนคู่ที่ชน และคู่แรกทับกันกี่นาที', (
      tester,
    ) async {
      await pump(tester, events: clashing);

      expect(find.bySemanticsLabel('นัดหมาย 3 รายการ'), findsOneWidget);
      expect(find.text('มีนัดชนกัน 1 คู่'), findsOneWidget);
      expect(
        find.text('“พบลูกค้า” กับ “กินข้าวกับทีม” ทับกัน 30 นาที'),
        findsOneWidget,
      );
    });

    testWidgets('แถบเตือนอยู่เหนือหัวหมวดและตาราง', (tester) async {
      await pump(tester, events: clashing);

      final banner = tester.getRect(find.text('มีนัดชนกัน 1 คู่'));
      expect(banner.bottom, lessThan(tester.getRect(find.text('นัดหมาย')).top));
      expect(
        banner.bottom,
        lessThan(tester.getRect(find.byType(HourGrid)).top),
      );
    });

    testWidgets('screen reader อ่านแถบเตือนเป็นประโยคเดียว', (tester) async {
      await pump(tester, events: clashing);

      expect(
        find.bySemanticsLabel(
          'มีนัดชนกัน 1 คู่ “พบลูกค้า” กับ “กินข้าวกับทีม” ทับกัน 30 นาที',
        ),
        findsOneWidget,
      );
    });

    testWidgets('หลายคู่บอกจำนวนคู่ รายละเอียดเป็นคู่ที่เริ่มก่อน', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            id: 'c',
            title: 'ค',
            start: const Duration(hours: 10, minutes: 30),
            end: const Duration(hours: 11, minutes: 30),
          ),
          _event(
            id: 'a',
            title: 'ก',
            start: const Duration(hours: 9),
            end: const Duration(hours: 12),
          ),
          _event(
            id: 'b',
            title: 'ข',
            start: const Duration(hours: 10),
            end: const Duration(hours: 11),
          ),
        ],
      );

      expect(find.text('มีนัดชนกัน 3 คู่'), findsOneWidget);
      expect(find.text('“ก” กับ “ข” ทับกัน 60 นาที'), findsOneWidget);
    });

    testWidgets('ป้ายนับอยู่ข้างชื่อหมวด ไม่ยืดเป็นแถบเต็มบรรทัด', (
      tester,
    ) async {
      // Container ที่มี alignment ยืดเต็มความกว้างที่ Wrap ให้ (เจอใน smoke)
      await pump(tester, events: clashing);

      final title = tester.getRect(find.text('นัดหมาย'));
      final count = tester.getRect(
        find.descendant(
          of: find.bySemanticsLabel('นัดหมาย 3 รายการ'),
          matching: find.byType(Container),
        ),
      );
      expect(count.width, lessThan(80));
      expect(count.left, greaterThan(title.right));
      expect(count.top, lessThan(title.bottom));
    });

    testWidgets('นัดไม่ชนกัน ไม่มีแถบเตือน และวันว่างไม่มีเลขศูนย์', (
      tester,
    ) async {
      await pump(tester);
      expect(find.bySemanticsLabel('นัดหมาย'), findsOneWidget);

      await pump(tester, events: [_event()]);
      expect(find.bySemanticsLabel('นัดหมาย 1 รายการ'), findsOneWidget);
      expect(find.textContaining('มีนัดชนกัน'), findsNothing);
    });

    testWidgets('บอกจำนวนงานที่กำลังทำ', (tester) async {
      await pump(
        tester,
        tasks: [
          _task(title: 'งานหนึ่ง', startDate: _today),
          _task(title: 'งานสอง', startDate: _today),
        ],
        section: DayViewSection.tasks,
      );

      expect(
        find.bySemanticsLabel('กำลังทำในวันนี้ 2 รายการ'),
        findsOneWidget,
      );
    });

    testWidgets('หัวหมวดเป็น heading', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        events: [_event()],
        tasks: [_task(startDate: _today)],
      );

      for (final title in ['กำลังทำในวันนี้', 'นัดหมาย']) {
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(isHeader: true),
          reason: title,
        );
      }
      handle.dispose();
    });
  });

  group('หัวข้อวันที่', () {
    testWidgets('ชื่อวันกับวันที่ คู่เดือนและปี พ.ศ.', (tester) async {
      await pump(tester);

      expect(find.text('จันทร์ 24'), findsOneWidget);
      expect(find.text('สิงหาคม 2569'), findsOneWidget);
    });

    testWidgets('เป็น heading ที่อ่านวันที่เต็ม และบอกว่าเป็นวันนี้', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      final heading = tester.getSemantics(
        find.descendant(
          of: find.byType(DayHeading),
          matching: find.bySemanticsLabel(
            'วันจันทร์ที่ 24 สิงหาคม 2569 วันนี้',
          ),
        ),
      );
      expect(heading, isSemantics(isHeader: true));

      await pump(tester, date: DateTime(2026, 8, 26));
      expect(find.text('พุธ 26'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DayHeading),
          matching: find.bySemanticsLabel('วันพุธที่ 26 สิงหาคม 2569'),
        ),
        findsOneWidget,
        reason: 'วันอื่นไม่บอกว่าเป็นวันนี้',
      );
      handle.dispose();
    });

    testWidgets('สองบรรทัดเสมอ วันนี้กับวันอื่นสูงเท่ากัน หัวข้อไม่ขึ้นลง', (
      tester,
    ) async {
      Rect heading() => tester.getRect(find.byType(DayHeading));

      await pump(tester);
      final today = heading();
      expect(
        tester.getRect(find.text('สิงหาคม 2569')).top,
        greaterThanOrEqualTo(tester.getRect(find.text('จันทร์ 24')).bottom),
        reason: 'เดือนอยู่บรรทัดของตัวเอง แม้วันนี้ไม่มีปุ่มข้างหัวข้อ',
      );

      await pump(tester, date: DateTime(2026, 8, 26));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('สิงหาคม 2569')).top,
        greaterThanOrEqualTo(tester.getRect(find.text('พุธ 26')).bottom),
      );
      expect(heading().height, today.height);
      expect(heading().top, today.top);
    });

    testWidgets('ไม่ได้ดูวันนี้ ปุ่มกลับมาวันนี้อยู่แถวเดียวกับหัวข้อ', (
      tester,
    ) async {
      await pump(tester, date: DateTime(2026, 8, 26));

      final title = tester.getRect(find.text('พุธ 26'));
      final button = tester.getRect(find.text('กลับมาวันนี้'));
      expect(button.left, greaterThan(title.right));
      expect(button.top, lessThan(title.bottom));
    });

    testWidgets('ปุ่มกลับมาวันนี้เป็นโหนดของตัวเอง ไม่กินทั้งแถวหัวข้อ', (
      tester,
    ) async {
      // ถ้ารวมเข้ากับแถว TalkBack ไฮไลต์ทั้งแถวเป็นปุ่มนี้ (เจอใน smoke)
      final handle = tester.ensureSemantics();
      await pump(tester, date: DateTime(2026, 8, 26));

      final node = tester.getRect(find.bySemanticsLabel('กลับมาวันนี้'));
      expect(node.left, greaterThan(tester.getRect(find.text('พุธ 26')).right));
      expect(node.width, lessThan(400));
      handle.dispose();
    });
  });

  group('เลือกวันจากปฏิทิน', () {
    Finder dateButton() => find.bySemanticsLabel('เปิดปฏิทิน เลือกวันอื่น');

    testWidgets('แตะหัวข้อแล้วเปิดปฏิทิน เลือกแล้วส่งวันนั้นออกไป', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('จันทร์ 24'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDatePickerSheet), findsOneWidget);
      await pickDayAndConfirm(tester, '28');

      expect(selected, [DateTime(2026, 8, 28)]);
    });

    testWidgets('ปุ่มเปิดปฏิทินของ screen reader สั่งได้จริง', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      final node = tester.getSemantics(dateButton());
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
        node.id,
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();

      expect(find.text('สิงหาคม 2569'), findsWidgets);
      expect(find.byType(AppDatePickerSheet), findsOneWidget);
      handle.dispose();
    });

    testWidgets('ปิดปฏิทินโดยไม่เลือก วันที่ไม่เปลี่ยน', (tester) async {
      await pump(tester);

      await tester.tap(dateButton());
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(find.byType(AppDatePickerSheet), findsNothing);
      expect(selected, isEmpty);
    });

    testWidgets('วันที่เก่าเกินช่วงปกติยังเปิดปฏิทินได้', (tester) async {
      // showDatePicker เดิม assert ทันทีถ้าค่าตั้งต้นอยู่นอกช่วง ตัวเลือกของแอป
      // ไม่มีช่วงจำกัด ต้องเปิดที่เดือนของวันนั้นได้
      await pump(tester, date: DateTime(2001, 3, 15));

      await tester.tap(dateButton());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('มีนาคม 2544'), findsWidgets);
      expect(pickerConfirm, findsOneWidget);
    });
  });

  group('แถบสัปดาห์', () {
    testWidgets('จันทร์ถึงอาทิตย์ของสัปดาห์ที่มีวันที่เลือก', (tester) async {
      await pump(tester, date: DateTime(2026, 8, 26));

      final strip = find.byType(WeekStrip);
      for (var day = 24; day <= 30; day++) {
        expect(
          find.descendant(of: strip, matching: find.text('$day')),
          findsOneWidget,
          reason: '$day',
        );
      }
      expect(
        find.descendant(of: strip, matching: find.text('31')),
        findsNothing,
      );
      final labels = [
        for (final day in ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'])
          tester
              .getCenter(find.descendant(of: strip, matching: find.text(day)))
              .dx,
      ];
      expect(labels, orderedEquals([...labels]..sort()));
    });

    testWidgets('ช่องที่เลือกพื้นสี Time และ screen reader รู้ว่าเลือกอยู่', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, date: DateTime(2026, 8, 26));

      // ก้อนสีของวันที่เลือกเป็นชั้นเดียวที่อยู่ใต้ตัวเลขของช่องนั้น
      final pill = find.descendant(
        of: find.byType(WeekStrip),
        matching: find.byType(AnimatedPositioned),
      );
      expect(
        (tester
                    .widget<DecoratedBox>(
                      find.descendant(
                        of: pill,
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as BoxDecoration)
            .color,
        timeAccent.hex,
      );
      expect(
        tester.getRect(pill).center.dx,
        moreOrLessEquals(
          tester
              .getCenter(
                find.descendant(
                  of: find.byType(WeekStrip),
                  matching: find.text('26'),
                ),
              )
              .dx,
        ),
      );
      expect(
        tester.getSemantics(dayCell('วันพุธที่ 26 สิงหาคม 2569')),
        isSemantics(isSelected: true, isButton: true),
      );
      handle.dispose();
    });

    testWidgets('แตะวันแล้วส่งวันนั้นออกไป แตะวันที่เลือกอยู่ไม่ทำอะไร', (
      tester,
    ) async {
      await pump(tester, date: DateTime(2026, 8, 26));

      await tester.tap(
        find.descendant(of: find.byType(WeekStrip), matching: find.text('29')),
      );
      await tester.tap(
        find.descendant(of: find.byType(WeekStrip), matching: find.text('26')),
      );
      await tester.pump();

      expect(selected, [DateTime(2026, 8, 29)]);
    });

    testWidgets('ปัดซ้ายไปสัปดาห์ถัดไป ปัดขวาไปสัปดาห์ก่อนหน้า ทีละ 7 วัน', (
      tester,
    ) async {
      await pump(tester);

      await tester.drag(find.byType(WeekStrip), const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(WeekStrip), const Offset(200, 0));
      await tester.pumpAndSettle();

      expect(shifts, [7, -7]);
    });

    testWidgets('ลากนิดเดียวช้า ๆ ไม่นับว่าปัด', (tester) async {
      await pump(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WeekStrip)),
      );
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(-5, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(shifts, isEmpty);
    });

    testWidgets('screen reader เลื่อนสัปดาห์ได้จาก action ของช่องวัน', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      final node = tester.getSemantics(dayCell('วันพุธที่ 26 สิงหาคม 2569'));
      final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
      for (final label in ['สัปดาห์ถัดไป', 'สัปดาห์ก่อนหน้า']) {
        owner.performAction(
          node.id,
          SemanticsAction.customAction,
          CustomSemanticsAction.getIdentifier(
            CustomSemanticsAction(label: label),
          ),
        );
        await tester.pump();
      }

      expect(shifts, [7, -7]);
      handle.dispose();
    });

    testWidgets('วันนี้มีจุดบอก และคำอ่านบอกว่าเป็นวันนี้', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, date: DateTime(2026, 8, 26));

      expect(dayCell('วันจันทร์ที่ 24 สิงหาคม 2569 วันนี้'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('วันที่มีนัดชนมีป้าย "!" และคำอ่านบอกว่ามีนัดชนกัน', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final thursday = DateTime(2026, 8, 27);
      await pump(
        tester,
        weekEvents: [
          _event(date: thursday),
          _event(id: 'e2', date: thursday),
          // วันศุกร์มีนัดเดียว ไม่ชนกับใคร
          _event(id: 'e3', date: DateTime(2026, 8, 28)),
        ],
      );

      expect(
        find.descendant(of: find.byType(WeekStrip), matching: find.text('!')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('วันพฤหัสบดีที่ 27 สิงหาคม 2569 มีนัดชนกัน'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('วันศุกร์ที่ 28 สิงหาคม 2569'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('ไม่ส่งนัดทั้งสัปดาห์มา ใช้นัดของวันที่เปิดอยู่ติดป้าย', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(),
          _event(id: 'e2'),
        ],
      );

      expect(
        find.descendant(of: find.byType(WeekStrip), matching: find.text('!')),
        findsOneWidget,
      );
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

    testWidgets('เวลาที่ติดมากับ "ตอนนี้" ไม่ทำให้ปุ่มโผล่ค้าง', (
      tester,
    ) async {
      // ถ้าเทียบ date กับตอนนี้ทั้งก้อนโดยไม่ตัดเวลา ปุ่มจะขึ้นทั้งวัน
      final handle = tester.ensureSemantics();
      await pump(tester, now: DateTime(2026, 8, 24, 14, 30));

      expect(
        find.descendant(
          of: find.byType(DayHeading),
          matching: find.bySemanticsLabel(
            'วันจันทร์ที่ 24 สิงหาคม 2569 วันนี้',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('กลับมาวันนี้'), findsNothing);
      handle.dispose();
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

    testWidgets('แถวงานตัวเดียวกับ Space ในการ์ดต่อโปรเจกต์ ไม่มีช่องติ๊ก', (
      tester,
    ) async {
      await pump(
        tester,
        section: DayViewSection.tasks,
        projects: [
          _project(),
          _project(id: 'p2', name: 'สุขภาพ', color: 'pink'),
        ],
        tasks: [
          _task(title: 'หน้าแรก', projectId: 'p1', startDate: _today),
          _task(title: 'วิ่ง', projectId: 'p2', startDate: _today),
          _task(title: 'หน้าติดต่อ', projectId: 'p1', startDate: _today),
        ],
      );

      expect(find.byType(TaskCard), findsNWidgets(3));
      expect(find.byType(ProjectCardHeader), findsNWidgets(2));
      expect(find.text('รีแบรนด์เว็บไซต์'), findsOneWidget);
      expect(find.text('สุขภาพ'), findsOneWidget);
      expect(
        find.byType(TaskDoneBox),
        findsNothing,
        reason: 'มุมมองนี้พาไปที่งานใน Space ตามเดิม ไม่ได้ติ๊กงานที่นี่',
      );
      // งานของโปรเจกต์เดียวกันอยู่ใต้หัวการ์ดเดียวกัน
      final header = tester.getRect(find.text('รีแบรนด์เว็บไซต์'));
      final first = tester.getRect(find.text('หน้าแรก'));
      final second = tester.getRect(find.text('หน้าติดต่อ'));
      expect(first.top, greaterThan(header.bottom));
      expect(second.top, greaterThan(first.bottom));
      expect(
        tester.getRect(find.text('สุขภาพ')).top,
        greaterThan(second.bottom),
      );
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

  group('ตารางรายชั่วโมง', () {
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
      expect(find.byType(HourGrid), findsNothing);
    });

    testWidgets('วาด 08:00–18:00 เป็นอย่างน้อย', (tester) async {
      await pump(tester, events: [_event()]);

      final grid = find.byType(HourGrid);
      for (var hour = 8; hour < 18; hour++) {
        final label = '${hour.toString().padLeft(2, '0')}:00';
        expect(
          find.descendant(of: grid, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(
        find.descendant(of: grid, matching: find.text('07:00')),
        findsNothing,
      );
      expect(
        tester.getSize(grid).height,
        greaterThanOrEqualTo(10 * hourHeight),
      );
    });

    testWidgets('ขยายถึงชั่วโมงของนัดที่เช้าหรือดึกกว่า รวมเวลาเดินทาง', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            kind: EventKind.onsite,
            start: const Duration(hours: 7, minutes: 30),
            end: const Duration(hours: 8, minutes: 30),
            travelMinutes: 45,
          ),
          _event(
            id: 'e2',
            start: const Duration(hours: 19),
            end: const Duration(hours: 20, minutes: 15),
          ),
        ],
      );

      final grid = find.byType(HourGrid);
      expect(
        find.descendant(of: grid, matching: find.text('06:00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: grid, matching: find.text('20:00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: grid, matching: find.text('05:00')),
        findsNothing,
      );
      expect(
        find.descendant(of: grid, matching: find.text('21:00')),
        findsNothing,
      );
    });

    testWidgets('บล็อกวางตามเวลาจริง หนึ่งชั่วโมงสูงเท่า hourHeight', (
      tester,
    ) async {
      tall(tester);
      await pump(
        tester,
        events: [
          _event(
            title: 'เช้า',
            start: const Duration(hours: 9),
          ),
          _event(
            id: 'e2',
            title: 'บ่าย',
            start: const Duration(hours: 13),
            end: const Duration(hours: 14, minutes: 30),
          ),
        ],
      );

      final morning = tester.getRect(block('เช้า'));
      final afternoon = tester.getRect(block('บ่าย'));
      expect(morning.height, hourHeight);
      expect(afternoon.height, hourHeight * 1.5);
      expect(afternoon.top - morning.top, hourHeight * 4);
    });

    testWidgets('บล็อกสั้นสูงอย่างน้อย 44 ชื่อยาวตัดด้วย ellipsis', (
      tester,
    ) async {
      final longName = 'ชื่อที่ยาวมาก' * 6;
      await pump(
        tester,
        events: [
          _event(
            title: longName,
            start: const Duration(hours: 9),
            end: const Duration(hours: 9, minutes: 10),
          ),
        ],
      );

      expect(tester.getSize(block(longName)).height, hourGridMinBlock);
      final title = tester.widget<Text>(find.text(longName));
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('บล็อกสูงพอ ชื่อยาวได้สองบรรทัด', (tester) async {
      final longName = 'ชื่อที่ยาวมาก' * 6;
      await pump(
        tester,
        events: [
          _event(
            title: longName,
            start: const Duration(hours: 9),
            end: const Duration(hours: 11),
          ),
        ],
      );

      expect(tester.widget<Text>(find.text(longName)).maxLines, 2);
    });

    testWidgets('บล็อกขึ้นชื่อ เวลาและประเภท พื้นสีโปรเจกต์', (tester) async {
      await pump(
        tester,
        projects: [_project(name: 'สุขภาพ', color: 'pink')],
        events: [
          _event(projectId: 'p1', end: const Duration(hours: 10, minutes: 30)),
        ],
      );

      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      expect(find.text('09:30–10:30 · ออนไลน์'), findsOneWidget);
      expect(
        tester.widget<Material>(block('สแตนด์อัพทีม')).color,
        paletteColorOf('pink').hex,
      );
    });

    testWidgets('นัดที่ไม่สังกัดโปรเจกต์เป็นสีเทาของกล่องเข้า', (tester) async {
      await pump(tester, events: [_event(kind: EventKind.onsite)]);

      expect(
        tester.widget<Material>(block('สแตนด์อัพทีม')).color,
        inboxColor.hex,
      );
    });

    testWidgets('คำอ่านของบล็อกมีชื่อ เวลา ประเภท โปรเจกต์ และเวลาออกเดินทาง', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        projects: [_project(name: 'สุขภาพ')],
        events: [
          _event(
            projectId: 'p1',
            kind: EventKind.onsite,
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
          _event(id: 'e2', title: 'คุยงาน'),
        ],
      );

      expect(
        find.bySemanticsLabel(
          'สแตนด์อัพทีม, 14:00 ถึง 15:00, ออนไซต์, สุขภาพ, '
          'ออกเดินทาง 13:30 เดินทาง 30 นาที',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('คุยงาน, 09:30 ถึง 10:00, ออนไลน์, กล่องเข้า'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('screen reader อ่านบล็อกตามเวลาเริ่ม ไม่ใช่ซ้ายไปขวา', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tall(tester);
      await pump(
        tester,
        events: [
          // ออกเดินทาง 09:30 จึงได้คอลัมน์ซ้าย แต่ตัวนัดเริ่ม 11:00
          _event(
            id: 'a',
            title: 'พบลูกค้า',
            kind: EventKind.onsite,
            travelMinutes: 90,
            start: const Duration(hours: 11),
            end: const Duration(hours: 12),
          ),
          // คอลัมน์ขวา แต่เริ่มก่อน
          _event(
            id: 'b',
            title: 'คุยงาน',
            start: const Duration(hours: 10, minutes: 30),
            end: const Duration(hours: 11, minutes: 30),
          ),
          _event(
            id: 'c',
            title: 'บ่าย',
            start: const Duration(hours: 13),
            end: const Duration(hours: 14),
          ),
        ],
      );

      expect(
        tester.getRect(block('พบลูกค้า')).left,
        lessThan(tester.getRect(block('คุยงาน')).left),
        reason: 'นัดที่เริ่มทีหลังอยู่คอลัมน์ซ้าย',
      );
      final order = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          for (final title in ['พบลูกค้า', 'คุยงาน', 'บ่าย'])
            if (node.label.startsWith('$title, ')) title,
      ];
      expect(order, ['คุยงาน', 'พบลูกค้า', 'บ่าย']);
      handle.dispose();
    });

    testWidgets('แตะบล็อกแล้วส่งนัดนั้นกลับไปให้เปิดฟอร์มแก้ไข', (
      tester,
    ) async {
      await pump(tester, events: [_event()]);

      await tester.tap(find.text('สแตนด์อัพทีม'));
      await tester.pump();

      expect(openedEvents.single.id, 'e1');
    });

    testWidgets('เส้นตอนนี้มีเฉพาะวันนี้ ตามเวลาของนาฬิกา', (tester) async {
      await pump(
        tester,
        events: [_event()],
        now: DateTime(2026, 8, 24, 10, 15),
      );
      expect(find.text('10:15'), findsOneWidget);

      await pump(
        tester,
        events: [_event(date: DateTime(2026, 8, 25))],
        date: DateTime(2026, 8, 25),
        now: DateTime(2026, 8, 24, 10, 15),
      );
      expect(find.text('10:15'), findsNothing);
    });

    testWidgets('ตอนนี้อยู่นอกช่วงที่วาด ไม่มีเส้นลอยนอกตาราง', (tester) async {
      await pump(tester, events: [_event()], now: DateTime(2026, 8, 24, 22, 5));

      expect(find.text('22:05'), findsNothing);
    });
  });

  group('Travel block', () {
    testWidgets('นัดออนไซต์มี Travel block บอกเวลาออกเดินทางเหนือบล็อกนัด', (
      tester,
    ) async {
      tall(tester);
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

      expect(find.text('ออกเดินทาง 13:15'), findsOneWidget);
      expect(find.text('เดินทาง 45 นาที'), findsOneWidget);
      final travel = tester.getRect(find.text('ออกเดินทาง 13:15'));
      final event = tester.getRect(block('สแตนด์อัพทีม'));
      expect(travel.bottom, lessThanOrEqualTo(event.top));
      expect(travel.left, greaterThanOrEqualTo(event.left));
    });

    testWidgets('เวลาเดินทางศูนย์นาที ไม่มี Travel block', (tester) async {
      // "ออกเดินทาง 09:30 เดินทาง 0 นาที" ไม่ได้บอกอะไรผู้ใช้เลย
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        events: [_event(kind: EventKind.onsite, travelMinutes: 0)],
      );

      expect(find.textContaining('ออกเดินทาง'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('ออกเดินทาง')), findsNothing);
      expect(find.text('สแตนด์อัพทีม'), findsOneWidget, reason: 'บล็อกยังอยู่');
      handle.dispose();
    });

    testWidgets('นัดออนไลน์ไม่มี Travel block', (tester) async {
      await pump(tester, events: [_event()]);

      expect(find.textContaining('ออกเดินทาง'), findsNothing);
    });

    testWidgets('เวลาเดินทางล้นข้ามเที่ยงคืน อ่านเป็นเวลาปลายวัน', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        // ตอนนี้ไม่ใช่เที่ยงคืน ป้ายของเส้นตอนนี้จะได้ไม่ซ้ำกับป้าย 00:00
        now: DateTime(2026, 8, 24, 12, 30),
        events: [
          _event(
            kind: EventKind.onsite,
            start: const Duration(minutes: 15),
            end: const Duration(hours: 1),
          ),
        ],
      );

      expect(blockLabel('สแตนด์อัพทีม'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('ออกเดินทาง 23:45 เดินทาง 30 นาที')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(HourGrid),
          matching: find.text('00:00'),
        ),
        findsOneWidget,
        reason: 'ตารางเริ่มเที่ยงคืน ไม่ย้อนไปวันก่อน',
      );
      handle.dispose();
    });
  });

  group('นัดที่ชนกัน', () {
    testWidgets('ทุกใบมีป้าย "ชนกับ …" พร้อมไอคอน ไม่ใช่บอกด้วยสีอย่างเดียว', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _event(
            title: 'พบลูกค้า',
            start: const Duration(hours: 10, minutes: 30),
            end: const Duration(hours: 12),
          ),
          _event(
            id: 'e2',
            title: 'กินข้าวกับทีม',
            start: const Duration(hours: 11, minutes: 30),
            end: const Duration(hours: 12, minutes: 30),
          ),
        ],
      );

      expect(find.text('ชนกับ “กินข้าวกับทีม”'), findsOneWidget);
      expect(find.text('ชนกับ “พบลูกค้า”'), findsOneWidget);
      for (final title in ['พบลูกค้า', 'กินข้าวกับทีม']) {
        expect(
          find.descendant(
            of: block(title),
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsOneWidget,
          reason: title,
        );
      }
    });

    testWidgets('สองนัดที่ชนวางคู่กัน กว้างเท่ากัน ไม่ทับกัน', (tester) async {
      tall(tester);
      await pump(
        tester,
        events: [
          _event(
            title: 'พบลูกค้า',
            start: const Duration(hours: 10, minutes: 30),
            end: const Duration(hours: 12),
          ),
          _event(
            id: 'e2',
            title: 'กินข้าวกับทีม',
            start: const Duration(hours: 11, minutes: 30),
            end: const Duration(hours: 12, minutes: 30),
          ),
          _event(
            id: 'e3',
            title: 'บ่าย',
            start: const Duration(hours: 14),
            end: const Duration(hours: 15),
          ),
        ],
      );

      final left = tester.getRect(block('พบลูกค้า'));
      final right = tester.getRect(block('กินข้าวกับทีม'));
      final alone = tester.getRect(block('บ่าย'));
      expect(right.left, greaterThan(left.right));
      expect(right.width, closeTo(left.width, 0.01));
      expect(alone.width, greaterThan(left.width * 2));
      expect(alone.left, left.left);
    });

    testWidgets('สามนัดชนกัน ป้ายบอกจำนวน และคำอ่านบอกนัดที่ชนครบ', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tall(tester);
      await pump(
        tester,
        events: [
          _event(
            id: 'a',
            title: 'ก',
            start: const Duration(hours: 9),
            end: const Duration(hours: 12),
          ),
          _event(
            id: 'b',
            title: 'ข',
            start: const Duration(hours: 10),
            end: const Duration(hours: 11),
          ),
          _event(
            id: 'c',
            title: 'ค',
            start: const Duration(hours: 10, minutes: 30),
            end: const Duration(hours: 11, minutes: 30),
          ),
        ],
      );

      expect(find.text('ชนกับ 2 นัด'), findsNWidgets(3));
      expect(
        find.bySemanticsLabel(
          'ข, 10:00 ถึง 11:00, ออนไลน์, กล่องเข้า, ชนกับ “ก” และ “ค”',
        ),
        findsOneWidget,
      );
      final lefts = {
        for (final title in ['ก', 'ข', 'ค']) tester.getRect(block(title)).left,
      };
      expect(lefts, hasLength(3), reason: 'สามคอลัมน์');
      handle.dispose();
    });

    testWidgets(
      'ชนเพราะเวลาเดินทางอย่างเดียวก็ยังเตือน และบอกว่ารวมเวลาเดินทาง',
      (tester) async {
        // นัดออนไซต์ 14:00 ต้องออก 13:30 ส่วนนัดออนไลน์จบ 13:45 ตัวนัดไม่ทับกัน
        tall(tester);
        await pump(
          tester,
          events: [
            _event(
              title: 'คุยสเปกแอป',
              start: const Duration(hours: 12, minutes: 30),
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

        expect(find.text('ชนกับ “พบลูกค้า”'), findsOneWidget);
        expect(find.text('ชนกับ “คุยสเปกแอป”'), findsOneWidget);
        expect(
          find.text(
            '“คุยสเปกแอป” กับ “พบลูกค้า” ทับกัน 15 นาที รวมเวลาเดินทาง',
          ),
          findsOneWidget,
        );
      },
    );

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
      expect(find.textContaining('มีนัดชนกัน'), findsNothing);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    });

    testWidgets('บล็อกเตี้ยที่ชน ป้ายไม่พอที่ ไอคอนเตือนขึ้นหน้าชื่อแทน', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        textScale: 1.3,
        events: [
          _event(
            title: 'สั้นหนึ่ง',
            start: const Duration(hours: 9),
            end: const Duration(hours: 9, minutes: 15),
          ),
          _event(
            id: 'e2',
            title: 'สั้นสอง',
            start: const Duration(hours: 9, minutes: 5),
            end: const Duration(hours: 9, minutes: 20),
          ),
        ],
      );

      expect(find.textContaining('ชนกับ “'), findsNothing);
      for (final title in ['สั้นหนึ่ง', 'สั้นสอง']) {
        expect(
          find.descendant(
            of: block(title),
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsOneWidget,
          reason: title,
        );
      }
      expect(find.bySemanticsLabel(RegExp('ชนกับ “สั้นสอง”')), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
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
        reason: 'กดปุ่มในบล็อกต้องไม่เปิดฟอร์มแก้ไขที่อยู่ข้างหลังไปด้วย',
      );
    });

    testWidgets('คอลัมน์แคบเหลือแค่ไอคอน แต่ยังกดได้และอ่านว่าเข้าประชุม', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 1600);
      addTearDown(tester.view.reset);
      await pump(
        tester,
        events: [
          for (final (i, title) in ['ก', 'ข', 'ค'].indexed)
            _event(
              id: title,
              title: title,
              start: Duration(hours: 9, minutes: i * 10),
              meetingLink: 'https://meet.example.com/$i',
            ),
        ],
      );

      expect(find.text('เข้าประชุม'), findsNothing);
      expect(find.bySemanticsLabel('เข้าประชุม'), findsNWidgets(3));
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: block('ข'),
          matching: find.byIcon(Icons.videocam_rounded),
        ),
      );
      await tester.pump();
      expect(joined, [Uri.parse('https://meet.example.com/1')]);
      expect(openedEvents, isEmpty);
      handle.dispose();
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

  group('การเคลื่อนไหว', () {
    double opacityOfContent(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(PageEnter),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    testWidgets('เปลี่ยนวันแล้วเนื้อจางเข้า หัวข้อกับแถบสัปดาห์ไม่จาง', (
      tester,
    ) async {
      await pump(tester, events: [_event()]);
      expect(opacityOfContent(tester), 1, reason: 'เปิดครั้งแรกไม่เล่น');

      await pump(tester, date: DateTime(2026, 8, 25));
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacityOfContent(tester), inExclusiveRange(0, 1));
      expect(
        find.ancestor(
          of: find.byType(WeekStrip),
          matching: find.byType(PageEnter),
        ),
        findsNothing,
      );

      await tester.pumpAndSettle();
      expect(opacityOfContent(tester), 1);
    });

    testWidgets('ลดการเคลื่อนไหว เปลี่ยนวันแล้วเนื้อขึ้นเต็มทันที', (
      tester,
    ) async {
      await pump(tester, events: [_event()], reduceMotion: true);
      await pump(
        tester,
        date: DateTime(2026, 8, 25),
        reduceMotion: true,
      );

      expect(opacityOfContent(tester), 1);
      expect(tester.binding.transientCallbackCount, 0);
      expect(
        tester
            .widget<AnimatedPositioned>(
              find.descendant(
                of: find.byType(WeekStrip),
                matching: find.byType(AnimatedPositioned),
              ),
            )
            .duration,
        Duration.zero,
      );
    });

    /// ตัวอักษรของช่องวัน [day] ในแถบสัปดาห์ (ชื่อวัน เลขวัน และจุดวันนี้)
    Finder weekCell(String day) => find
        .ancestor(
          of: find.descendant(
            of: find.byType(WeekStrip),
            matching: find.text(day),
          ),
          matching: find.byType(Column),
        )
        .first;

    /// ก้อนสีของวันที่เลือกอยู่ใต้ช่องวัน [day] ตอนนี้หรือไม่
    bool pillUnder(WidgetTester tester, String day) {
      final pill = tester.getRect(
        find.descendant(
          of: find.byType(WeekStrip),
          matching: find.byType(AnimatedPositioned),
        ),
      );
      return (pill.center.dx - tester.getCenter(weekCell(day)).dx).abs() < 1;
    }

    /// สไตล์ที่ชื่อวัน (ตัวแรก) กับเลขวัน (ตัวที่สอง) ของช่องวาดอยู่ตอนนี้
    List<TextStyle> textOf(WidgetTester tester, String day) => [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.descendant(of: weekCell(day), matching: find.byType(RichText)),
      ))
        paragraph.text.style!,
    ];

    testWidgets('ลดการเคลื่อนไหว เลือกวันแล้วช่องในแถบสัปดาห์เปลี่ยนสีทันที', (
      tester,
    ) async {
      await pump(tester, events: [_event()], reduceMotion: true);
      await pump(
        tester,
        date: DateTime(2026, 8, 25),
        reduceMotion: true,
      );

      final t = Theme.of(
        tester.element(find.byType(WeekStrip)),
      ).extension<AppTokens>()!;
      expect(pillUnder(tester, '25'), isTrue);
      expect(pillUnder(tester, '24'), isFalse);
      final [weekday, number] = textOf(tester, '25');
      expect(weekday.color, t.inkOnAccent);
      expect(weekday.fontWeight, FontWeight.w700);
      expect(number.color, t.inkOnAccent);
      expect(number.fontWeight, FontWeight.w800);
      final [_, oldNumber] = textOf(tester, '24');
      expect(oldNumber.color, t.ink);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('ปิดหน้าระหว่างเปลี่ยนวัน ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      await pump(tester, events: [_event()]);
      await pump(tester, date: DateTime(2026, 8, 25));
      // easeOutBack ของก้อนสีถึงช่องใหม่ตั้งแต่ราวหนึ่งในสามของเวลา
      await tester.pump(motionNav * 0.1);
      expect(opacityOfContent(tester), inExclusiveRange(0, 1));
      expect(pillUnder(tester, '25'), isFalse, reason: 'ก้อนสียังเลื่อนอยู่');

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('ข้อมูลแน่นบนจอแคบ', () {
    testWidgets('กว้าง 320 ตัวอักษร 1.3 เท่า ทุกกล่องไม่ล้น', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final longName = 'ชื่อที่ยาวมาก' * 8;

      for (final section in DayViewSection.values) {
        await pump(
          tester,
          section: section,
          textScale: 1.3,
          date: DateTime(2026, 8, 26),
          projects: [_project(name: longName)],
          tasks: [
            _task(
              title: longName,
              projectId: 'p1',
              startDate: DateTime(2026, 8, 26),
            ),
          ],
          events: [
            _event(
              title: longName,
              projectId: 'p1',
              kind: EventKind.onsite,
              start: const Duration(hours: 14),
              end: const Duration(hours: 15),
              date: DateTime(2026, 8, 26),
            ),
            _event(
              id: 'e2',
              title: longName,
              meetingLink: 'https://meet.example.com/a',
              start: const Duration(hours: 14, minutes: 30),
              end: const Duration(hours: 15, minutes: 30),
              date: DateTime(2026, 8, 26),
            ),
            _event(
              id: 'e3',
              title: longName,
              meetingLink: 'https://meet.example.com/b',
              start: const Duration(hours: 14, minutes: 40),
              end: const Duration(hours: 14, minutes: 50),
              date: DateTime(2026, 8, 26),
            ),
          ],
        );
        expect(tester.takeException(), isNull, reason: '$section');

        await pump(
          tester,
          section: section,
          textScale: 1.3,
          date: DateTime(2026, 8, 26),
          onAddEvent: () {},
          onAddTask: () {},
        );
        expect(tester.takeException(), isNull, reason: 'ว่าง $section');
      }
    });
  });

  group('ตัวสลับมุมมอง', () {
    Future<void> pumpToggle(
      WidgetTester tester, {
      required double width,
      required double scale,
      required String selected,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 640);
      addTearDown(tester.view.reset);
      // เผื่อช่องที่สี่ "ปฏิทิน" ของ ticket 08 ไว้ตั้งแต่ตอนนี้
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SegmentToggle<String>(
              values: const ['ไทม์ไลน์', 'วันนี้', 'นัดหมาย', 'ปฏิทิน'],
              selected: selected,
              labelOf: (label) => label,
              accent: timeAccent,
              onTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('จอกว้างพอ สี่ช่องกว้างเท่ากันเต็มแถว ไม่ต้องเลื่อน', (
      tester,
    ) async {
      await pumpToggle(tester, width: 800, scale: 1, selected: 'นัดหมาย');

      expect(find.byType(SingleChildScrollView), findsNothing);
      final widths = {
        for (final label in ['ไทม์ไลน์', 'วันนี้', 'นัดหมาย', 'ปฏิทิน'])
          tester.getSize(find.bySemanticsLabel(label)).width,
      };
      expect(widths, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ไม่พอวางเท่ากัน เลื่อนแนวนอนได้ และช่องที่เลือกอยู่ในจอ', (
      tester,
    ) async {
      await pumpToggle(tester, width: 320, scale: 1.3, selected: 'ปฏิทิน');

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      final screen = Offset.zero & tester.view.physicalSize;
      final cell = tester.getRect(find.bySemanticsLabel('ปฏิทิน'));
      expect(screen.contains(cell.topLeft), isTrue);
      expect(screen.contains(cell.bottomRight - const Offset(1, 1)), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ชื่อยาวไม่พอช่องเท่ากันแต่รวมกันพอ ช่องกว้างตามชื่อเต็มแถว', (
      tester,
    ) async {
      // ฟอนต์ของเทสต์กว้างตัวละ 14 ช่อง "AAAAAAAAAA" ต้องการ 140 + 32 ส่วน
      // "B" กับ "C" ต้องการ 46 รวม 264 พอแถว 300 แต่ช่องเท่ากันได้แค่ 100
      // ถ้าใช้แถบเลื่อน แถบจะหดเหลือ 264 และไม่เต็มแถว (เจอใน smoke)
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(300, 400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Center(
              child: SegmentToggle<String>(
                values: const ['AAAAAAAAAA', 'B', 'C'],
                selected: 'C',
                labelOf: (label) => label,
                accent: timeAccent,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.getSize(find.byType(SegmentToggle<String>)).width, 300);
      final long = tester.getSize(find.bySemanticsLabel('AAAAAAAAAA')).width;
      final short = tester.getSize(find.bySemanticsLabel('B')).width;
      expect(long, closeTo(172 + 12, 1));
      expect(short, closeTo(46 + 12, 1));
    });

    testWidgets('ช่องที่เลือกเป็นพื้นสี Time ตัวอักษรเกือบดำ', (tester) async {
      await pumpToggle(tester, width: 800, scale: 1, selected: 'วันนี้');

      final text = tester.widget<Text>(find.text('วันนี้'));
      expect(text.style?.color, const Color(0xFF0D0D12));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == timeAccent.hex,
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('วันนี้')),
        isSemantics(isSelected: true),
      );
    });
  });

  testWidgets('ธีมมืดวาดได้ครบไม่ล้น', (tester) async {
    tall(tester);
    await pump(
      tester,
      theme: buildDarkTheme(),
      now: DateTime(2026, 8, 24, 9, 45),
      projects: [_project()],
      tasks: [_task(projectId: 'p1', startDate: _today)],
      events: [
        _event(projectId: 'p1', kind: EventKind.onsite),
        _event(id: 'e2', meetingLink: 'https://meet.example.com/a'),
      ],
    );

    expect(find.byType(HourGrid), findsOneWidget);
    expect(
      tester.widget<Material>(block('สแตนด์อัพทีม').first).color,
      isNot(Colors.transparent),
    );
    expect(tester.takeException(), isNull);
    expect(
      Theme.of(
        tester.element(find.byType(HourGrid)),
      ).extension<AppTokens>()!.dark,
      isTrue,
    );
  });
}
