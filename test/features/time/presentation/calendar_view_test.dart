import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/calendar_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// วันศุกร์ที่ 4 ธันวาคม 2569 — วันนี้ของทุกเทสต์ในไฟล์นี้
final _today = DateTime(2026, 12, 4);
final _december = DateTime(2026, 12);
final _utc = DateTime.utc(2026, 12);

DateTime _dec(int day) => DateTime(2026, 12, day);

Duration _at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

final _project = Project(
  id: 'p1',
  name: 'Pitch Q1',
  color: 'green',
  createdAt: _utc,
  updatedAt: _utc,
);

Event _event(
  String title, {
  required DateTime date,
  required Duration start,
  required Duration end,
  String? projectId = 'p1',
  EventKind kind = EventKind.online,
}) => Event(
  id: title,
  title: title,
  date: date,
  start: start,
  end: end,
  kind: kind,
  projectId: projectId,
  createdAt: _utc,
  updatedAt: _utc,
);

Task _task(String title, {DateTime? end, bool done = false}) => Task(
  id: title,
  title: title,
  done: done,
  endDate: end,
  projectId: 'p1',
  createdAt: _utc,
  updatedAt: _utc,
);

Subscription _service(
  String name, {
  required DateTime billing,
  bool autoRenew = true,
}) => Subscription(
  id: name,
  name: name,
  category: SubCategory.entertain,
  billingCycle: BillingCycle.monthly,
  price: 419,
  nextBillingDate: billing,
  autoRenew: autoRenew,
  createdAt: _utc,
  updatedAt: _utc,
);

final Event _client = _event(
  'พบลูกค้าที่สยามพารากอน',
  date: _dec(4),
  start: _at(10, 30),
  end: _at(12),
  kind: EventKind.onsite,
);
final Event _lunch = _event(
  'กินข้าวกับทีม',
  date: _dec(4),
  start: _at(11, 30),
  end: _at(13),
  projectId: null,
);
final Event _sprint = _event(
  'ประชุมสรุปสปรินต์',
  date: _dec(4),
  start: _at(14),
  end: _at(15),
);
final List<Event> _events = [
  _sprint,
  _lunch,
  _client,
  _event('รีวิวงาน', date: _dec(10), start: _at(9), end: _at(10)),
];
final Task _slides = _task('เตรียมสไลด์นำเสนอ', end: _dec(4));
final List<Task> _tasks = [
  _slides,
  _task('เสร็จไปแล้ว', end: _dec(4), done: true),
  _task('ส่งรายงาน', end: _dec(8)),
];
final Subscription _netflix = _service(
  'Netflix',
  billing: DateTime(2026, 9, 4),
);
final List<Subscription> _subscriptions = [
  _netflix,
  _service('Spotify', billing: _dec(18), autoRenew: false),
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  late List<int> shifts;
  late List<DateTime> selected;
  late List<Event> openedEvents;
  late List<Task> openedTasks;
  late List<Subscription> openedSubscriptions;

  setUp(() {
    shifts = [];
    selected = [];
    openedEvents = [];
    openedTasks = [];
    openedSubscriptions = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    DateTime? month,
    DateTime? date,
    List<Event>? dayEvents,
    bool loadingDay = false,
    bool showCharges = true,
    bool reduceMotion = false,
    ThemeData? theme,
    List<Subscription>? subscriptions,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? buildLightTheme(),
        locale: const Locale('th'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('th')],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Scaffold(
          body: CalendarView(
            month: month ?? _december,
            monthEvents: _events,
            date: date ?? _today,
            dayEvents: loadingDay ? null : dayEvents ?? _events,
            projects: [_project],
            tasks: _tasks,
            subscriptions: subscriptions ?? _subscriptions,
            showCharges: showCharges,
            now: DateTime(2026, 12, 4, 9),
            onShiftMonth: shifts.add,
            onSelectDate: selected.add,
            onOpenEvent: openedEvents.add,
            onOpenTask: openedTasks.add,
            onOpenSubscription: openedSubscriptions.add,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('หัวและตารางเดือน', () {
    testWidgets('หัวข้อเป็นเดือนกับปี พ.ศ. และเป็น heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(find.text('ธันวาคม 2569'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('ธันวาคม 2569')),
        isSemantics(isHeader: true, isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('หน้าไม่ใช่รายการ screen reader ไม่บอกลำดับหรือจำนวน', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // ListView ทำให้ TalkBack อ่านหัวเดือนว่า "1 of 7. In list. 7 items"
      final counted = <SemanticsNode>[];
      bool visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.scrollChildCount != null || node.indexInParent != null) {
          counted.add(node);
        }
        node.visitChildren(visit);
        return true;
      }

      final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
      visit(owner.rootSemanticsNode!);
      expect(counted, isEmpty);
      semantics.dispose();
    });

    testWidgets('ปุ่ม ‹ › เลื่อนเดือนทีละเดือน', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
      await tester.tap(find.bySemanticsLabel('เดือนก่อนหน้า'));

      expect(shifts, [1, -1]);
      expect(selected, isEmpty, reason: 'เปลี่ยนเดือนไม่เปลี่ยนวันที่เลือก');
      semantics.dispose();
    });

    testWidgets('ช่องวันอ่านวันที่เต็มกับทุกอย่างที่มีเป็นคำ', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            'วันศุกร์ที่ 4 ธันวาคม 2569 วันนี้ '
            'มีงานครบกำหนด มีนัดหมาย มีวันตัดเงิน มีนัดชนกัน',
          ),
        ),
        isSemantics(isButton: true, isSelected: true),
      );
      expect(
        find.bySemanticsLabel('วันอังคารที่ 8 ธันวาคม 2569 มีงานครบกำหนด'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('วันพฤหัสบดีที่ 10 ธันวาคม 2569 มีนัดหมาย'),
        findsOneWidget,
      );
      // ปิดต่ออายุ: วันที่บันทึกวันเดียว
      expect(
        find.bySemanticsLabel('วันศุกร์ที่ 18 ธันวาคม 2569 มีวันตัดเงิน'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('วันพุธที่ 9 ธันวาคม 2569'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('วันนอกเดือนจาง แตะไม่ได้ และ screen reader ข้าม', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // ธันวาคม 2569 เริ่มวันอังคาร ช่องแรกคือจันทร์ 30 พ.ย.
      expect(find.bySemanticsLabel(RegExp('พฤศจิกายน')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('มกราคม')), findsNothing);
      await tester.tap(find.text('30').first);
      expect(selected, isEmpty);
      semantics.dispose();
    });

    testWidgets('แตะวันแล้วเลือกวันนั้น วันที่เลือกอยู่แล้วไม่ส่งซ้ำ', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('9'));
      await tester.tap(find.text('4'));

      expect(selected, [_dec(9)]);
    });

    testWidgets('วันที่มีนัดชนมีป้าย "!" ทั้งในช่องและในคำอธิบาย', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(ConflictMark), findsNWidgets(2));
      for (final label in ['งานครบกำหนด', 'นัดหมาย', 'ตัดเงิน', 'นัดชนกัน']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('วันที่เลือกอยู่เดือนอื่น ไม่มีช่องไหนถูกเลือก', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, month: DateTime(2027));

      expect(find.text('มกราคม 2570'), findsOneWidget);
      expect(
        tester.semantics.find(find.bySemanticsLabel(RegExp('มกราคม 2570 '))),
        isNot(isSemantics(isSelected: true)),
      );
      // รายการใต้ตารางยังเป็นของวันที่เลือก
      expect(find.text('ศุกร์ 4 ธ.ค. · วันนี้'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('ลดการเคลื่อนไหว เปลี่ยนเดือนแล้วตารางขึ้นเต็มทันที', (
      tester,
    ) async {
      await pump(tester, reduceMotion: true);
      await pump(tester, month: DateTime(2027), reduceMotion: true);

      final fades = tester.widgetList<FadeTransition>(
        find.descendant(
          of: find.byType(PageEnter),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(fades.map((fade) => fade.opacity.value), everyElement(1));
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('เปลี่ยนเดือนแล้วไม่มีเงาวันที่เลือกค้างในช่องเดิม', (
      tester,
    ) async {
      // วันที่เลือก 4 ธ.ค. อยู่แถวแรกคอลัมน์ศุกร์ ช่องเดียวกับ 1 ม.ค. 2570
      await pump(tester);
      await pump(tester, month: DateTime(2027));
      await tester.pump(const Duration(milliseconds: 50));

      // กล่องที่ AnimatedContainer ของแต่ละช่องวาด ไม่ใช่เครื่องหมายข้างใน
      final fills = [
        for (final cell in find.byType(AnimatedContainer).evaluate())
          (tester
                      .widget<Container>(
                        find
                            .descendant(
                              of: find.byWidget(cell.widget),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration?)
              ?.color,
      ].nonNulls;
      expect(fills, isEmpty);
    });

    testWidgets('เปลี่ยนเดือนแล้วตารางจางเข้าตาม motionPage', (tester) async {
      await pump(tester);
      await pump(tester, month: DateTime(2027));

      final grid = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(PageEnter).first,
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(grid.opacity.value, lessThan(1));
      await tester.pumpAndSettle();
      expect(grid.opacity.value, 1);
    });

    /// สีพื้นที่ AnimatedContainer ของช่องวัน [day] วาดอยู่ตอนนี้
    Color? fillOf(WidgetTester tester, String day) {
      final cell = find.ancestor(
        of: find.text(day),
        matching: find.byType(AnimatedContainer),
      );
      final box = tester.widget<Container>(
        find.descendant(of: cell, matching: find.byType(Container)).first,
      );
      return (box.decoration as BoxDecoration?)?.color;
    }

    /// ความทึบกับระยะที่รายการของวันที่เลือกถูกขยับลงอยู่ตอนนี้
    (double, double) dayList(WidgetTester tester) {
      final list = find.byType(PageEnter).last;
      final fade = tester.widget<FadeTransition>(
        find.descendant(of: list, matching: find.byType(FadeTransition)).first,
      );
      final shift = tester.widget<Transform>(
        find.descendant(of: list, matching: find.byType(Transform)).first,
      );
      return (fade.opacity.value, shift.transform.getTranslation().y);
    }

    testWidgets('ลดการเคลื่อนไหว เปลี่ยนวันแล้วช่องและรายการเป็นวันใหม่ทันที', (
      tester,
    ) async {
      await pump(tester, reduceMotion: true);
      expect(fillOf(tester, '10'), isNull);

      await pump(tester, date: _dec(10), reduceMotion: true);

      expect(fillOf(tester, '10'), timeAccent.hex);
      expect(fillOf(tester, '4'), isNull);
      expect(dayList(tester), (1.0, 0.0));
      expect(find.text('รีวิวงาน'), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('ปิดปฏิทินระหว่างเปลี่ยนวัน ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      await pump(tester);
      await pump(tester, date: _dec(10));
      await tester.pump(motionPage * 0.4);
      final (opacity, _) = dayList(tester);
      expect(opacity, inExclusiveRange(0, 1));
      expect(fillOf(tester, '10'), isNot(timeAccent.hex));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('รายการของวันที่เลือก', () {
    testWidgets('นัดเรียงตามเวลาพร้อม "ชนกับ …" แล้วงาน แล้วบริการ', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ศุกร์ 4 ธ.ค. · วันนี้'), findsOneWidget);
      final order = [
        'พบลูกค้าที่สยามพารากอน',
        'กินข้าวกับทีม',
        'ประชุมสรุปสปรินต์',
        'เตรียมสไลด์นำเสนอ',
        'Netflix',
      ].map((title) => tester.getTopLeft(find.text(title)).dy).toList();
      expect(order, [...order]..sort());

      expect(find.text('ชนกับ “กินข้าวกับทีม”'), findsOneWidget);
      expect(find.text('ชนกับ “พบลูกค้าที่สยามพารากอน”'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(2));
      // งานที่เสร็จแล้วและงานของวันอื่นไม่ขึ้น
      expect(find.text('เสร็จไปแล้ว'), findsNothing);
      expect(find.text('ส่งรายงาน'), findsNothing);
      expect(find.text('งาน · Pitch Q1 · ครบกำหนดวันนี้'), findsOneWidget);
      expect(find.text('ตัดเงินวันนี้ · รายเดือน'), findsOneWidget);
      expect(find.text('฿419'), findsOneWidget);
      // นัดในกล่องเข้าบอกว่าอยู่กล่องเข้า
      expect(find.text('กล่องเข้า'), findsOneWidget);
    });

    testWidgets('บริการใช้ไอคอนบริการขนาดเล็กสุด ไม่มีไอคอนเป็นตัวอักษร', (
      tester,
    ) async {
      await pump(
        tester,
        subscriptions: [
          _netflix.copyWith(icon: 'netflix'),
          _service('ยิมใกล้บ้าน', billing: _dec(4)),
        ],
      );

      final tiles = tester
          .widgetList<ServiceIconTile>(find.byType(ServiceIconTile))
          .toList();
      expect(tiles.map((tile) => tile.icon), ['netflix', null]);
      expect(tiles.map((tile) => tile.size).toSet(), {ServiceIconTile.small});
      expect(find.text('ยิ'), findsOneWidget);
    });

    testWidgets('นัดที่ชนหลายใบบอกชื่อครบทุกใบ', (tester) async {
      final third = _event(
        'โทรหาลูกค้า',
        date: _dec(4),
        start: _at(11),
        end: _at(11, 45),
      );
      await pump(tester, dayEvents: [..._events, third]);

      expect(
        find.text('ชนกับ “พบลูกค้าที่สยามพารากอน” และ “กินข้าวกับทีม”'),
        findsOneWidget,
      );
    });

    testWidgets('แถวหนึ่งอ่านเป็นปุ่มเดียวที่มีชื่อและนัดที่ชน', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            RegExp('^10:30.*พบลูกค้าที่สยามพารากอน.*ชนกับ', dotAll: true),
          ),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      // หัวรายการอ่านวันที่เต็มแบบเดียวกับช่องวัน
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('วันศุกร์ที่ 4 ธันวาคม 2569 วันนี้'),
        ),
        isSemantics(isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('วันที่มีแถวเดียว กรอบของแถวไม่คลุมหัวรายการ', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, date: _dec(10));

      final card = find
          .ancestor(of: find.text('รีวิวงาน'), matching: find.byType(Material))
          .first;
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('รีวิวงาน')),
      );
      expect(node.rect.size, tester.getSize(card));
      semantics.dispose();
    });

    testWidgets('แตะแต่ละแถวแล้วเปิดของชนิดนั้น', (tester) async {
      await pump(tester);

      await tester.tap(find.text('กินข้าวกับทีม'));
      await tester.tap(find.text('เตรียมสไลด์นำเสนอ'));
      await tester.tap(find.text('Netflix'));

      expect(openedEvents, [_lunch]);
      expect(openedTasks, [_slides]);
      expect(openedSubscriptions, [_netflix]);
    });

    testWidgets('วันที่ไม่มีอะไรมีข้อความว่าง', (tester) async {
      await pump(tester, date: _dec(9));

      expect(find.text('พุธ 9 ธ.ค.'), findsOneWidget);
      expect(
        find.text('ไม่มีงาน นัดหมาย หรือวันตัดเงินในวันนี้'),
        findsOneWidget,
      );
    });

    testWidgets('วันของปีอื่นมีปี พ.ศ. ในหัวรายการ', (tester) async {
      await pump(tester, month: DateTime(2027), date: DateTime(2027, 1, 5));

      expect(find.text('อังคาร 5 ม.ค. 2570'), findsOneWidget);
    });

    testWidgets('ยังไม่ได้นัดของวัน ยังไม่ขึ้นรายการหรือข้อความว่าง', (
      tester,
    ) async {
      await pump(tester, date: _dec(9), loadingDay: true);

      expect(find.text('พุธ 9 ธ.ค.'), findsNothing);
      expect(find.textContaining('ไม่มีงาน'), findsNothing);
    });
  });

  group('ซ่อน Sub', () {
    testWidgets('ไม่มีเครื่องหมาย คำอธิบาย และรายการตัดเงิน', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, showCharges: false);

      expect(find.text('ตัดเงิน'), findsNothing);
      expect(find.text('Netflix'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('มีวันตัดเงิน')), findsNothing);
      expect(
        find.bySemanticsLabel(
          'วันศุกร์ที่ 4 ธันวาคม 2569 วันนี้ '
          'มีงานครบกำหนด มีนัดหมาย มีนัดชนกัน',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('วันศุกร์ที่ 18 ธันวาคม 2569'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('ข้อความว่างไม่พูดถึงวันตัดเงิน', (tester) async {
      await pump(tester, date: _dec(9), showCharges: false);

      expect(find.text('ไม่มีงานหรือนัดหมายในวันนี้'), findsOneWidget);
    });
  });

  testWidgets('ธีมมืด: ช่องที่เลือกเป็นสี Time และเครื่องหมายเป็นสีเข้ม', (
    tester,
  ) async {
    await pump(tester, theme: buildDarkTheme());

    expect(tester.takeException(), isNull);
    final selectedCell = tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text('4'),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    final decoration = selectedCell.decoration! as BoxDecoration;
    expect(decoration.color, isNotNull);
    expect(
      tester.renderObject<RenderParagraph>(find.text('4')).text.style?.color,
      const Color(0xFF0D0D12),
    );
  });
}
