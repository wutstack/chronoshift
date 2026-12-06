import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// "วันนี้" ที่ตรึงไว้ — วันศุกร์ที่ 4 ธันวาคม แบบเดียวกับ artboard
final _today = DateTime(2026, 12, 4);
final _utc = DateTime.utc(2026, 12);

final PaletteColor _green = projectColors.first;

Project _project({
  String id = 'p1',
  String name = 'ChronoShift',
  String color = 'green',
  DateTime? startDate,
  DateTime? endDate,
}) => Project(
  id: id,
  name: name,
  color: color,
  startDate: startDate,
  endDate: endDate,
  createdAt: _utc,
  updatedAt: _utc,
);

Task _task(
  String title,
  DateTime? start,
  DateTime? end, {
  String? projectId = 'p1',
  bool done = false,
}) => Task(
  id: title,
  title: title,
  projectId: projectId,
  startDate: start,
  endDate: end,
  done: done,
  createdAt: _utc,
  updatedAt: _utc,
);

DateTime _dec(int day) => DateTime(2026, 12, day);
DateTime _nov(int day) => DateTime(2026, 11, day);

Future<void> _pump(
  WidgetTester tester, {
  List<Project>? projects,
  List<Task> tasks = const [],
  ThemeData? theme,
  bool reduceMotion = false,
  double width = 390,
  double height = 900,
  ValueChanged<Task>? onOpenTask,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, height);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? buildLightTheme(),
      locale: const Locale('th'),
      supportedLocales: const [Locale('th')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: GanttView(
              projects: projects ?? [_project()],
              tasks: tasks,
              today: _today,
              onOpenProject: (_) {},
              onOpenTask: onOpenTask ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  // เฟรมถัดไปคือตอนที่รางกระโดดมาที่วันนี้
  await tester.pump();
}

Finder _scrollables() => find.descendant(
  of: find.byType(GanttView),
  matching: find.byType(Scrollable),
);

/// 0 = หัวตาราง, 1 = แนวตั้ง, 2 = ราง
ScrollController _track(WidgetTester tester) =>
    tester.widget<Scrollable>(_scrollables().at(2)).controller!;

Rect _viewport(WidgetTester tester) => tester.getRect(_scrollables().at(2));

/// แถบของงานหาจากคำอ่านที่ขึ้นต้นด้วยชื่องาน (ชิปขึ้นต้นด้วย "เลื่อนไปดู")
Finder _bar(String title) => find.bySemanticsLabel(RegExp('^$title '));

Finder _chip(String title) =>
    find.bySemanticsLabel(RegExp('^เลื่อนไปดู $title '));

AppTokens _tokens(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(GanttView))).extension<AppTokens>()!;

/// แถบทึบทุกแถบที่เป็นสี [color]
Finder _solidBars(Color color) => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).color == color &&
      (w.decoration as BoxDecoration).borderRadius ==
          BorderRadius.circular(8),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('หัวข้อ', () {
    testWidgets('หัวข้อ "ไทม์ไลน์" เป็น heading พร้อมจำนวนโปรเจกต์และงาน', (
      tester,
    ) async {
      await _pump(
        tester,
        tasks: [
          _task('ก', _dec(3), _dec(5)),
          _task('ข', _dec(4), null, projectId: null),
          _task('ไม่มีวันที่', null, null),
        ],
      );

      final title = tester
          .getSemantics(find.bySemanticsLabel('ไทม์ไลน์'))
          .getSemanticsData();
      expect(title.flagsCollection.isHeader, isTrue);
      expect(title.headingLevel, 1);
      expect(
        find.bySemanticsLabel('1 โปรเจกต์ 2 งานที่มีวันที่'),
        findsOneWidget,
      );
      expect(find.text('1 โปรเจกต์ ·'), findsOneWidget);
      expect(find.text('2 งานที่มีวันที่'), findsOneWidget);
    });

    testWidgets('ไม่มีโปรเจกต์ คำบรรยายมีแค่จำนวนงาน', (tester) async {
      await _pump(
        tester,
        projects: const [],
        tasks: [_task('ก', _dec(4), _dec(4), projectId: null)],
      );

      expect(find.text('1 งานที่มีวันที่'), findsOneWidget);
      expect(find.textContaining('โปรเจกต์ ·'), findsNothing);
    });

    testWidgets('จอว่างมีแค่หัวข้อ ไม่มีคำบรรยายและปุ่มไปวันนี้', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: TimelineHeading()),
        ),
      );

      expect(find.text('ไทม์ไลน์'), findsOneWidget);
      expect(find.text('ไปวันนี้'), findsNothing);
    });

    testWidgets('ปุ่มไปวันนี้ซ่อนตอนวันนี้อยู่ในจอ จองที่ไว้ หัวข้อไม่ขยับ', (
      tester,
    ) async {
      await _pump(
        tester,
        width: 320,
        projects: [
          _project(startDate: _nov(1), endDate: _dec(31)),
        ],
      );

      expect(find.text('ไปวันนี้').hitTestable(), findsNothing);
      expect(find.bySemanticsLabel('ไปวันนี้'), findsNothing);
      final titleBefore = tester.getRect(find.text('ไทม์ไลน์'));
      final gridBefore = tester.getRect(_scrollables().at(1));

      _track(tester).jumpTo(0);
      await tester.pump();

      expect(find.text('ไปวันนี้').hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('ไปวันนี้'), findsOneWidget);
      expect(tester.getRect(find.text('ไทม์ไลน์')), titleBefore);
      expect(tester.getRect(_scrollables().at(1)), gridBefore);
    });

    testWidgets('ไปวันนี้เลื่อนแบบมีการเคลื่อนไหว', (tester) async {
      await _pump(
        tester,
        projects: [_project(startDate: _nov(1), endDate: _dec(31))],
      );
      final track = _track(tester);
      final atToday = track.offset;
      track.jumpTo(0);
      await tester.pump();

      await tester.tap(find.text('ไปวันนี้'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(track.offset, greaterThan(0));
      expect(track.offset, lessThan(atToday), reason: 'ยังเลื่อนไม่ถึง');

      await tester.pumpAndSettle();
      expect(track.offset, atToday);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วไปวันนี้ทันที', (tester) async {
      await _pump(
        tester,
        reduceMotion: true,
        projects: [_project(startDate: _nov(1), endDate: _dec(31))],
      );
      final track = _track(tester);
      final atToday = track.offset;
      track.jumpTo(0);
      await tester.pump();

      await tester.tap(find.text('ไปวันนี้'));
      await tester.pump();

      expect(track.offset, atToday);
    });

    testWidgets('ปิดไทม์ไลน์ระหว่างเลื่อนไปวันนี้ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await _pump(
        tester,
        projects: [_project(startDate: _nov(1), endDate: _dec(31))],
      );
      final track = _track(tester);
      final atToday = track.offset;
      track.jumpTo(0);
      await tester.pump();

      await tester.tap(find.text('ไปวันนี้'));
      await tester.pump();
      await tester.pump(motionPage * 0.4);
      expect(track.offset, inExclusiveRange(0, atToday));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('แถบ', () {
    testWidgets('แถวโปรเจกต์เป็นแถบจางสีโปรเจกต์ ขอบเข้มกว่าพื้น', (
      tester,
    ) async {
      await _pump(
        tester,
        projects: [_project(startDate: _dec(1), endDate: _dec(20))],
      );
      final t = _tokens(tester);

      // คำอธิบายสัญลักษณ์ใต้ตารางก็มีตัวอย่างแถบนี้ หาเฉพาะบนราง
      final band = find.descendant(
        of: _scrollables().at(2),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color ==
                  t.timelineBandOf(_green),
        ),
      );
      expect(band, findsOneWidget);
      final decoration =
          tester.widget<DecoratedBox>(band).decoration as BoxDecoration;
      expect(
        (decoration.border! as Border).top.color,
        t.timelineBandEdgeOf(_green),
      );
      expect(tester.getSize(band).height, 20);
      expect(
        find.bySemanticsLabel('ช่วงโปรเจกต์ ChronoShift 1–20 ธ.ค.'),
        findsOneWidget,
      );
    });

    testWidgets('แถวงานเป็นแถบทึบสีโปรเจกต์ มุม 8 สูง 24', (tester) async {
      await _pump(tester, tasks: [_task('ออกแบบ', _dec(3), _dec(6))]);
      final t = _tokens(tester);

      final bar = _solidBars(_green.hex);
      expect(bar, findsOneWidget);
      expect(tester.getSize(bar), const Size(4 * 36 - 6, 24));
      final decoration =
          tester.widget<DecoratedBox>(bar).decoration as BoxDecoration;
      // ธีมสว่างมีขอบเข้ม เขียวมะนาวบนพื้นขาวแทบมองไม่เห็น
      expect(
        (decoration.border! as Border).top.color,
        t.timelineBarEdgeOf(_green),
      );
      expect(find.bySemanticsLabel('ออกแบบ 3–6 ธ.ค.'), findsOneWidget);
    });

    testWidgets('ธีมมืดแถบสีสดไม่ต้องมีขอบ', (tester) async {
      await _pump(
        tester,
        theme: buildDarkTheme(),
        tasks: [_task('ออกแบบ', _dec(3), _dec(6))],
      );

      final decoration =
          tester.widget<DecoratedBox>(_solidBars(_green.hex)).decoration
              as BoxDecoration;
      expect(decoration.border, isNull);
    });

    testWidgets('งานในกล่องเข้าเป็นแถบสีเทา', (tester) async {
      await _pump(
        tester,
        projects: const [],
        tasks: [_task('ลอย', _dec(3), _dec(6), projectId: null)],
      );

      expect(_solidBars(inboxColor.hex), findsOneWidget);
    });

    testWidgets('งานที่เสร็จเป็นแถบเส้นประ ไม่ใช่แถบทึบ', (tester) async {
      await _pump(
        tester,
        tasks: [_task('โลโก้', _dec(3), _dec(6), done: true)],
      );
      final t = _tokens(tester);

      final dashed = tester.widget<DashedBorder>(
        find.descendant(
          of: find.byType(GanttView),
          matching: find.byType(DashedBorder),
        ).first,
      );
      expect(dashed.color, t.timelineDoneEdgeOf(_green));
      expect(dashed.radius, 8);
      expect(_solidBars(_green.hex), findsNothing);
      expect(find.bySemanticsLabel('โลโก้ 3–6 ธ.ค. เสร็จแล้ว'), findsOneWidget);
      final label = tester.widget<Text>(find.text('โลโก้'));
      expect(label.style!.decoration, TextDecoration.lineThrough);
    });

    testWidgets('งานเลยกำหนดมีป้าย "เลยกำหนด" ในท้ายแถบที่ยาวพอ', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ส่งแบบ', _nov(22), _dec(3))]);
      // ท้ายแถบอยู่ที่ 465 บนราง เลื่อนให้เห็นแถบยาว 240 จนถึงท้ายแถบ
      _track(tester).jumpTo(465 - 240);
      await tester.pump();

      final pill = tester.getRect(find.text('เลยกำหนด'));
      final bar = tester.getRect(_solidBars(_green.hex));
      expect(pill.right, lessThanOrEqualTo(bar.right));
      expect(pill.left, greaterThan(bar.left));
      expect(bar.right - pill.right, lessThan(12), reason: 'ชิดท้ายแถบ');
      expect(
        find.bySemanticsLabel('ส่งแบบ 22 พ.ย. – 3 ธ.ค. เลยกำหนด'),
        findsOneWidget,
      );
    });

    testWidgets('เลื่อนจนท้ายแถบหลุดขอบขวา ป้ายอยู่ท้ายส่วนที่เห็น', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ส่งแบบ', _nov(22), _dec(3))]);
      _track(tester).jumpTo(0);
      await tester.pump();

      final pill = tester.getRect(find.text('เลยกำหนด'));
      final viewport = _viewport(tester);
      final bar = tester.getRect(_solidBars(_green.hex));
      expect(bar.right, greaterThan(viewport.right), reason: 'ท้ายแถบนอกจอ');
      expect(pill.right, lessThanOrEqualTo(viewport.right));
      expect(viewport.right - pill.right, lessThan(12));
      expect(pill.left, greaterThan(bar.left));
    });

    testWidgets('ส่วนที่เห็นของแถบแคบกว่าป้าย ป้ายต่อท้ายแถบให้อ่านได้ครบ', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ส่งแบบ', _nov(22), _dec(3))]);
      // หน้าต่างเริ่ม 21 พ.ย. ท้ายแถบอยู่ที่ 13 × 36 − 3 = 465 บนราง
      // เลื่อนให้แถบโผล่ที่ขอบซ้ายแค่ 30
      _track(tester).jumpTo(465 - 30);
      await tester.pump();

      final pill = tester.getRect(find.text('เลยกำหนด'));
      final viewport = _viewport(tester);
      expect(pill.left, greaterThanOrEqualTo(viewport.left + 30));
      expect(pill.right, lessThanOrEqualTo(viewport.right));
    });

    testWidgets('แถบสั้นวางป้ายในตัวไม่พอ ป้ายต่อท้ายแถบบนราง', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('พาสปอร์ต', _dec(3), _dec(3))]);

      final pill = tester.getRect(find.text('เลยกำหนด'));
      final bar = tester.getRect(_solidBars(_green.hex));
      expect(pill.left, greaterThanOrEqualTo(bar.right));
      expect(pill.center.dy, closeTo(bar.center.dy, 1));
      expect(
        find.bySemanticsLabel('พาสปอร์ต 3 ธ.ค. เลยกำหนด'),
        findsOneWidget,
        reason: 'ป้ายข้างนอกไม่อ่านซ้ำ คำอ่านอยู่ที่แถบ',
      );
    });

    testWidgets('งานที่เสร็จแล้วหรือยังไม่ถึงกำหนด ไม่มีป้ายเลยกำหนด', (
      tester,
    ) async {
      await _pump(
        tester,
        tasks: [
          _task('เสร็จแล้วแต่เลย', _dec(1), _dec(2), done: true),
          _task('วันนี้', _dec(4), _dec(4)),
          _task('อนาคต', _dec(6), _dec(8)),
        ],
      );

      expect(find.text('เลยกำหนด'), findsNothing);
    });
  });

  group('วันนี้และวันหยุด', () {
    testWidgets('คอลัมน์วันนี้มีพื้นจาง เส้น 2 และเลขวันในวงกลมสี Today', (
      tester,
    ) async {
      await _pump(tester);
      final t = _tokens(tester);

      final circle = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration! as BoxDecoration).color == todayAccent.hex,
      );
      expect(circle, findsOneWidget);
      expect(
        find.descendant(of: circle, matching: find.text('4')),
        findsOneWidget,
      );
      // ศุกร์อื่นในหน้าต่างเป็นสีปกติ มีแค่ของวันนี้ที่เป็นสี Today
      final weekdays = tester.widgetList<Text>(find.text('ศ.'));
      expect(weekdays.length, greaterThan(1));
      expect(
        weekdays.where((w) => w.style!.color == t.timelineTodayInk),
        hasLength(1),
      );

      // คำอธิบายสัญลักษณ์ก็มีเส้นนี้ หาเฉพาะบนราง
      final line = find.descendant(
        of: _scrollables().at(2),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == t.timelineTodayInk,
        ),
      );
      expect(line, findsOneWidget);
      expect(tester.getSize(line).width, 2);
      expect(
        tester.getRect(line).center.dx,
        closeTo(tester.getRect(circle).center.dx, 0.5),
      );
      final column = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == t.timelineTodayFill,
      );
      expect(column, findsOneWidget);
      expect(tester.getSize(column).width, 36);
    });

    testWidgets('เสาร์–อาทิตย์เข้มกว่าวันธรรมดาทั้งบนรางและหัวตาราง', (
      tester,
    ) async {
      await _pump(tester);
      final t = _tokens(tester);

      final saturday = find.ancestor(
        of: find.text('ส.'),
        matching: find.byType(ColoredBox),
      );
      expect(
        tester.widget<ColoredBox>(saturday.first).color,
        t.timelineWeekend,
      );
      final friday = find.ancestor(
        of: find.text('พฤ.'),
        matching: find.byType(ColoredBox),
      );
      expect(tester.widget<ColoredBox>(friday.first).color, t.timelineDay);
      expect(
        t.timelineWeekend.computeLuminance(),
        lessThan(t.timelineDay.computeLuminance()),
      );
    });

    testWidgets('วันที่ 1 บอกชื่อเดือนแทนชื่อวัน', (tester) async {
      await _pump(tester);

      // ช่องแรกของหน้าต่างคือ 30 พ.ย. และ 1 ธ.ค. เป็นวันอังคาร
      expect(find.text('พ.ย.'), findsOneWidget);
      expect(find.text('ธ.ค.'), findsOneWidget);
      expect(
        tester.getRect(find.text('ธ.ค.')).center.dx,
        closeTo(tester.getRect(find.text('1')).center.dx, 0.5),
      );
      // อังคารอื่นยังเป็นชื่อวัน
      expect(find.text('อ.'), findsNWidgets(2));
    });

    for (final (width, center) in [(390.0, 127.0), (320.0, 92.0)]) {
      testWidgets('เปิดมาวันนี้อยู่ไม่เลยกลางราง จอ $width', (tester) async {
        await _pump(
          tester,
          width: width,
          projects: [_project(startDate: _nov(1), endDate: _dec(31))],
        );
        final circle = find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        );
        final viewport = _viewport(tester);

        // 390: เผื่อซ้ายราวสามวันตามภาพ 320: รางแคบ วันนี้อยู่กลางพอดี
        expect(
          tester.getRect(circle).center.dx - viewport.left,
          closeTo(center, 1),
        );
        expect(center, lessThanOrEqualTo(viewport.width / 2 + 1));
      });
    }

    testWidgets('หัวตารางไม่เป็นจุดหยุดของ screen reader', (tester) async {
      await _pump(tester);

      expect(find.bySemanticsLabel('ศ.'), findsNothing);
      expect(find.bySemanticsLabel('ธ.ค.'), findsNothing);
    });
  });

  group('ชิปวันที่ที่ขอบ', () {
    testWidgets('งานที่อยู่หลังช่วงที่เห็น มีชิปวันเริ่มที่ขอบขวา', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);

      expect(find.text('12 ธ.ค.'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      final chip = tester.getRect(_chip('ซิงก์'));
      final viewport = _viewport(tester);
      expect(viewport.right - chip.right, closeTo(6, 0.5));
      // ชิปอยู่แถวเดียวกับชื่องาน
      expect(
        chip.center.dy,
        closeTo(tester.getRect(find.text('ซิงก์')).center.dy, 1),
      );
    });

    testWidgets('งานที่อยู่ก่อนช่วงที่เห็น มีชิปวันจบที่ขอบซ้าย', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('สรุป', _nov(2), _nov(4))]);

      expect(find.text('4 พ.ย.'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
      final chip = tester.getRect(_chip('สรุป'));
      expect(chip.left - _viewport(tester).left, closeTo(6, 0.5));
    });

    testWidgets('งานปีหน้าบอกปี พ.ศ. บนชิป', (tester) async {
      await _pump(
        tester,
        tasks: [_task('ปีใหม่', DateTime(2027, 1, 5), DateTime(2027, 1, 6))],
      );

      expect(find.text('5 ม.ค. 2570'), findsOneWidget);
    });

    testWidgets('แถบที่เห็นอยู่และแถวโปรเจกต์ไม่มีชิป', (tester) async {
      await _pump(
        tester,
        projects: [_project(startDate: _dec(20), endDate: _dec(28))],
        tasks: [_task('อยู่ในจอ', _dec(3), _dec(5))],
      );

      expect(find.bySemanticsLabel(RegExp('^เลื่อนไปดู')), findsNothing);
    });

    testWidgets('แตะชิปแล้วเลื่อนจนเห็นแถบ และชิปหายไป', (tester) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);

      await tester.tap(_chip('ซิงก์'));
      await tester.pumpAndSettle();

      final bar = tester.getRect(_bar('ซิงก์'));
      final viewport = _viewport(tester);
      expect(bar.left, greaterThanOrEqualTo(viewport.left));
      expect(bar.right, lessThanOrEqualTo(viewport.right));
      // แถบสั้นกว่าจออยู่กลางช่องมอง
      expect(bar.center.dx, closeTo(viewport.center.dx, 1));
      expect(_chip('ซิงก์'), findsNothing);
    });

    testWidgets('แตะชิปซ้ายแล้วเลื่อนย้อนไปเห็นแถบในอดีต', (tester) async {
      await _pump(tester, tasks: [_task('สรุป', _nov(2), _nov(4))]);

      await tester.tap(_chip('สรุป'));
      await tester.pumpAndSettle();

      final bar = tester.getRect(_bar('สรุป'));
      final viewport = _viewport(tester);
      expect(bar.left, greaterThanOrEqualTo(viewport.left));
      expect(bar.right, lessThanOrEqualTo(viewport.right));
      expect(_chip('สรุป'), findsNothing);
    });

    testWidgets('แถบยาวกว่าจอ แตะชิปขวาแล้วเห็นต้นแถบ ไม่ข้ามไปปลาย', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ยาว', _dec(12), _dec(30))]);

      await tester.tap(_chip('ยาว'));
      await tester.pumpAndSettle();

      final bar = tester.getRect(_bar('ยาว'));
      final viewport = _viewport(tester);
      expect(bar.left, greaterThan(viewport.left));
      expect(bar.left - viewport.left, lessThan(36));
      expect(bar.right, greaterThan(viewport.right));
    });

    testWidgets('ช่องของแถบโผล่มาแค่ส่วนที่เว้นไว้ ยังไม่เห็นแถบ ชิปยังอยู่', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('สรุป', _nov(2), _nov(4))]);
      final track = _track(tester)
        // หน้าต่างเริ่ม 1 พ.ย. แถบกินช่องวันที่ 1–3 ขอบขวาของช่องอยู่ที่ 144
        // เลื่อนให้ช่องสุดท้ายโผล่มา 2 พิกเซล ซึ่งยังเป็นส่วนที่แถบเว้นไว้ 3
        ..jumpTo(144 - 2);
      await tester.pump();
      expect(_chip('สรุป'), findsOneWidget);

      track.jumpTo(144 - 10);
      await tester.pump();
      expect(_chip('สรุป'), findsNothing, reason: 'เห็นปลายแถบแล้ว');
    });

    testWidgets('ชิปอัปเดตตามการเลื่อนเอง', (tester) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);
      final track = _track(tester);

      track.jumpTo(track.position.maxScrollExtent);
      await tester.pump();
      expect(_chip('ซิงก์'), findsNothing);

      track.jumpTo(0);
      await tester.pump();
      expect(_chip('ซิงก์'), findsOneWidget);
    });

    testWidgets('ลากรางด้วยนิ้วแล้วชิปหายเมื่อแถบโผล่เข้ามา', (tester) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);

      await tester.drag(_scrollables().at(2), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(_track(tester).offset, greaterThan(200));
      expect(_chip('ซิงก์'), findsNothing);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วแตะชิปเลื่อนไปทันที', (tester) async {
      await _pump(
        tester,
        reduceMotion: true,
        tasks: [_task('ซิงก์', _dec(12), _dec(15))],
      );

      await tester.tap(_chip('ซิงก์'));
      await tester.pump();

      final bar = tester.getRect(_bar('ซิงก์'));
      expect(bar.center.dx, closeTo(_viewport(tester).center.dx, 1));
    });

    testWidgets('ไม่ลดการเคลื่อนไหว แตะชิปแล้วค่อย ๆ เลื่อน', (tester) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);
      final start = _track(tester).offset;

      await tester.tap(_chip('ซิงก์'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final midway = _track(tester).offset;
      await tester.pumpAndSettle();

      expect(midway, greaterThan(start));
      expect(midway, lessThan(_track(tester).offset));
    });

    testWidgets('ชิปเป็นปุ่มของ screen reader และแตะได้ 48', (tester) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);

      final data = tester.getSemantics(_chip('ซิงก์')).getSemanticsData();
      expect(data.label, 'เลื่อนไปดู ซิงก์ 12 ธ.ค.');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(tester.getSize(_chip('ซิงก์')).height, greaterThanOrEqualTo(48));

      tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
        tester.getSemantics(_chip('ซิงก์')).id,
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();
      expect(_chip('ซิงก์'), findsNothing);
    });

    testWidgets('ปิดไทม์ไลน์ระหว่างเลื่อนไปหาแถบ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await _pump(tester, tasks: [_task('ซิงก์', _dec(12), _dec(15))]);

      await tester.tap(_chip('ซิงก์'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('คอลัมน์ชื่อ หัวตาราง และคำอธิบาย', () {
    testWidgets('คอลัมน์ชื่อค้างที่เดิมตอนรางเลื่อนแนวนอน', (tester) async {
      await _pump(
        tester,
        projects: [_project(startDate: _nov(1), endDate: _dec(31))],
      );
      final before = tester.getRect(find.text('ChronoShift'));

      _track(tester).jumpTo(0);
      await tester.pump();

      expect(tester.getRect(find.text('ChronoShift')), before);
    });

    testWidgets('หัวตารางค้างที่เดิมตอนเลื่อนแนวตั้ง', (tester) async {
      await _pump(
        tester,
        height: 600,
        tasks: [
          for (var i = 0; i < 20; i++) _task('งาน $i', _dec(3), _dec(5)),
        ],
      );
      final header = tester.getRect(find.text('ศ.').first);
      final firstRow = tester.getRect(find.text('งาน 0'));

      await tester.drag(_scrollables().at(1), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.text('ศ.').first), header);
      expect(tester.getRect(find.text('งาน 0')).top, lessThan(firstRow.top));
    });

    testWidgets('คำอธิบายสัญลักษณ์สี่อย่างอยู่ใต้ตาราง', (tester) async {
      await _pump(tester, tasks: [_task('ก', _dec(3), _dec(5))]);

      final lastRow = tester.getRect(find.text('ก'));
      for (final label in ['ช่วงโปรเจกต์', 'งาน', 'เสร็จแล้ว', 'วันนี้']) {
        expect(find.text(label), findsOneWidget, reason: label);
        expect(
          tester.getRect(find.text(label)).top,
          greaterThan(lastRow.bottom),
          reason: label,
        );
      }
    });

    testWidgets('ข้อมูลใหม่ดันขอบซ้ายออกไป รางเลื่อนตามจนยังเห็นวันนี้', (
      tester,
    ) async {
      await _pump(tester);
      final circle = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
            (w.decoration! as BoxDecoration).color == todayAccent.hex,
      );
      final before = tester.getRect(circle);

      // โปรเจกต์ที่เริ่มเมื่อเดือนก่อนมาจาก stream ทีหลัง
      await _pump(
        tester,
        projects: [_project(startDate: _nov(1), endDate: _dec(5))],
      );
      await tester.pump();

      expect(tester.getRect(circle), before);
      expect(_track(tester).offset, greaterThan(1000));
    });

    testWidgets('ชื่อกล่องเข้าเป็นโหนดของตัวเอง ไม่รวมกับทั้งคอลัมน์', (
      tester,
    ) async {
      await _pump(
        tester,
        tasks: [
          _task('ก', _dec(3), _dec(5)),
          _task('ลอย', _dec(3), _dec(5), projectId: null),
        ],
      );

      final inbox = tester.getSemantics(find.bySemanticsLabel('กล่องเข้า'));
      expect(inbox.rect.height, 48);
      expect(inbox.getSemanticsData().label, 'กล่องเข้า');
    });

    testWidgets('แตะชื่องานแล้วเรียกเปิดงานนั้น', (tester) async {
      final opened = <Task>[];
      await _pump(
        tester,
        tasks: [_task('ก', _dec(3), _dec(5))],
        onOpenTask: opened.add,
      );

      await tester.tap(find.text('ก'));

      expect(opened.single.title, 'ก');
    });
  });
}
