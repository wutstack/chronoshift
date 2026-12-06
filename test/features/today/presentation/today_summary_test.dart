import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_bento.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_heading.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_watermark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../../helpers/app_fonts.dart';
import '../domain/today_digest_test.dart'
    show at, day, digest, event, hm, sub, task;

/// วันที่มีงานสามงาน (เลยกำหนดหนึ่ง) นัดสองนัด และบริการที่ตัดเงินในเจ็ดวัน
TodayDigest _busyDay() => digest(
  tasks: [
    task('ส่งแบบร่าง', end: day(2)),
    task('เตรียมสไลด์', end: day(4)),
    task('อ่านเอกสาร', start: day(3), end: day(9)),
  ],
  events: [
    event('พบลูกค้า', start: hm(10, 30), end: hm(12)),
    event('สรุปสปรินต์', start: hm(14), end: hm(15)),
  ],
  subscriptions: [
    sub('Netflix', next: day(4), price: 419),
    sub('Spotify', next: day(5), price: 149),
    sub('iCloud+', next: day(7), price: 35),
  ],
);

/// วาง [child] ในหน้าจอกว้าง [width] ที่ตัวอักษรขยายตาม [scaler]
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 400,
  TextScaler scaler = TextScaler.noScaling,
  bool dark = false,
  bool disableAnimations = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 1200);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? buildDarkTheme() : buildLightTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: scaler, disableAnimations: disableAnimations),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

TodayBento _bento(
  TodayDigest digest, {
  bool showCharges = true,
  VoidCallback? onOpenTasks,
  VoidCallback? onOpenEvents,
  VoidCallback? onOpenCharges,
}) => TodayBento(
  digest: digest,
  showCharges: showCharges,
  onOpenTasks: onOpenTasks ?? () {},
  onOpenEvents: onOpenEvents ?? () {},
  onOpenCharges: onOpenCharges ?? () {},
);

/// จำนวนบรรทัดที่ข้อความ [text] ถูกวาดจริง
int _lines(WidgetTester tester, String text) => tester
    .renderObject<RenderParagraph>(find.text(text))
    .getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    )
    .map((box) => box.top.round())
    .toSet()
    .length;

Finder _tile(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;

void main() {
  setUpAll(() async {
    // วัดความกว้างและการตัดคำต้องใช้ฟอนต์จริง
    await loadAppFonts();
  });

  group('หัวข้อ', () {
    testWidgets('คำทักทาย แล้ววันนี้มีกี่งานกี่นัดเป็นป้าย', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, TodayHeading(digest: _busyDay()));

      expect(find.text('อรุณสวัสดิ์'), findsOneWidget);
      expect(find.text('วันนี้มี'), findsOneWidget);
      expect(find.text('3 งาน'), findsOneWidget);
      expect(find.text('2 นัด'), findsOneWidget);
      // อ่านเป็นประโยคเดียว และเป็นหัวข้อของหน้า
      final data = tester
          .getSemantics(
            find.bySemanticsLabel('อรุณสวัสดิ์ วันนี้มี 3 งาน 2 นัด'),
          )
          .getSemanticsData();
      expect(data.headingLevel, 1);
      handle.dispose();
    });

    testWidgets('ป้ายขึ้นเฉพาะที่ไม่เป็นศูนย์', (tester) async {
      await _pump(
        tester,
        TodayHeading(
          digest: digest(
            events: [event('ประชุม', start: hm(14), end: hm(15))],
            now: at(15, 30),
          ),
        ),
      );

      expect(find.text('สวัสดีตอนบ่าย'), findsOneWidget);
      expect(find.text('1 นัด'), findsOneWidget);
      expect(find.textContaining('งาน'), findsNothing);
    });

    testWidgets('ไม่มีงานและนัดเลย ใช้ "วันนี้ยังว่าง"', (tester) async {
      await _pump(
        tester,
        TodayHeading(
          digest: digest(
            subscriptions: [sub('Netflix', next: day(4))],
            now: at(19),
          ),
        ),
      );

      expect(find.text('สวัสดีตอนเย็น'), findsOneWidget);
      expect(find.text('วันนี้ยังว่าง'), findsOneWidget);
      expect(find.text('วันนี้มี'), findsNothing);
    });

    for (final (name, scaler) in [
      ('1.3 เท่า', const TextScaler.linear(1.3)),
      ('แบบ Android 14', const NonlinearScaler()),
      ('2 เท่า', const TextScaler.linear(2)),
    ]) {
      testWidgets('จอ 320 ตัวอักษร$name ป้ายไม่ถูกตัดกลางก้อน', (tester) async {
        final many = digest(
          tasks: [for (var i = 0; i < 12; i++) task('งาน $i', end: day(4))],
          events: [
            for (var i = 0; i < 10; i++)
              event('นัด $i', start: hm(9 + i), end: hm(9 + i, 30)),
          ],
        );
        await _pump(
          tester,
          TodayHeading(digest: many),
          width: 320,
          scaler: scaler,
        );

        expect(tester.takeException(), isNull);
        for (final text in ['อรุณสวัสดิ์', 'วันนี้มี', '12 งาน', '10 นัด']) {
          expect(_lines(tester, text), 1, reason: text);
        }
      });
    }
  });

  group('กล่องตัวเลข', () {
    testWidgets('ตัวเลขทั้งสามกล่องมาจาก TodayDigest', (tester) async {
      await _pump(tester, _bento(_busyDay()));

      expect(find.text('งานวันนี้'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('เลยกำหนด 1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('ถัดไป 10:30'), findsOneWidget);
      // 419 + 149 + 35 ภายในเจ็ดวัน
      expect(find.text('฿603'), findsOneWidget);
      expect(find.text('3 บริการ · 7 วัน'), findsOneWidget);
    });

    testWidgets('ไม่มีงานเลยกำหนด ไม่มีป้ายเลยกำหนด', (tester) async {
      await _pump(
        tester,
        _bento(digest(tasks: [task('เตรียมสไลด์', end: day(4))])),
      );

      expect(find.textContaining('เลยกำหนด'), findsNothing);
      expect(find.text('ไม่มีนัดเหลือ'), findsOneWidget);
    });

    testWidgets('จอกว้าง งานวันนี้สูงสองแถวทางซ้าย อีกสองกล่องซ้อนทางขวา', (
      tester,
    ) async {
      await _pump(tester, _bento(_busyDay()));

      final tasks = tester.getRect(_tile('งานวันนี้'));
      final events = tester.getRect(_tile('นัดหมาย'));
      final charges = tester.getRect(_tile('ใกล้ตัดเงิน'));
      expect(events.left, greaterThan(tasks.right));
      expect(charges.left, events.left);
      expect(charges.top, greaterThan(events.bottom));
      expect(tasks.top, events.top);
      expect(tasks.bottom, charges.bottom);
      expect(tasks.height, greaterThanOrEqualTo(210));
    });

    testWidgets('ซ่อน Sub แล้วเหลือสองกล่องเรียงข้างกัน', (tester) async {
      await _pump(tester, _bento(_busyDay(), showCharges: false));

      expect(find.text('ใกล้ตัดเงิน'), findsNothing);
      expect(find.textContaining('฿'), findsNothing);
      final tasks = tester.getRect(_tile('งานวันนี้'));
      final events = tester.getRect(_tile('นัดหมาย'));
      expect(events.left, greaterThan(tasks.right));
      expect(events.height, tasks.height);
    });

    for (final (name, scaler) in [
      ('1.3 เท่า', const TextScaler.linear(1.3)),
      ('แบบ Android 14', const NonlinearScaler()),
    ]) {
      testWidgets('จอ 320 ตัวอักษร$name เรียงคอลัมน์เดียว ไม่ล้น', (
        tester,
      ) async {
        await _pump(tester, _bento(_busyDay()), width: 320, scaler: scaler);

        expect(tester.takeException(), isNull);
        final tasks = tester.getRect(_tile('งานวันนี้'));
        final events = tester.getRect(_tile('นัดหมาย'));
        final charges = tester.getRect(_tile('ใกล้ตัดเงิน'));
        expect(events.left, tasks.left);
        expect(events.top, greaterThan(tasks.bottom));
        expect(charges.top, greaterThan(events.bottom));
        for (final text in [
          'งานวันนี้',
          'เลยกำหนด 1',
          'ถัดไป 10:30',
          '3 บริการ · 7 วัน',
          '฿603',
        ]) {
          expect(_lines(tester, text), 1, reason: text);
        }
      });
    }

    testWidgets('ยอดเงินยาวจนไม่พอครึ่งจอ เรียงคอลัมน์เดียว', (tester) async {
      await _pump(
        tester,
        _bento(
          digest(subscriptions: [sub('ประกัน', next: day(5), price: 1234567)]),
        ),
        width: 360,
      );

      final tasks = tester.getRect(_tile('งานวันนี้'));
      final charges = tester.getRect(_tile('ใกล้ตัดเงิน'));
      expect(charges.left, tasks.left);
      expect(_lines(tester, '฿1,234,567'), 1);
    });

    testWidgets('แต่ละกล่องอ่านเป็นประโยคเดียวและแตะได้', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = <String>[];
      await _pump(
        tester,
        _bento(
          _busyDay(),
          onOpenTasks: () => opened.add('tasks'),
          onOpenEvents: () => opened.add('events'),
          onOpenCharges: () => opened.add('charges'),
        ),
      );

      for (final label in [
        'งานวันนี้ 3 งาน เลยกำหนด 1 งาน',
        'นัดหมาย 2 นัด นัดถัดไป 10:30',
        'ใกล้ตัดเงิน ฿603 ใน 7 วันข้างหน้า จาก 3 บริการ',
      ]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(isButton: true, hasTapAction: true),
          reason: label,
        );
      }

      await tester.tap(find.text('งานวันนี้'));
      await tester.tap(find.text('นัดหมาย'));
      await tester.tap(find.text('ใกล้ตัดเงิน'));
      expect(opened, ['tasks', 'events', 'charges']);
      handle.dispose();
    });

    testWidgets('ตัวเลขนับขึ้นจากศูนย์ทุกครั้งที่เข้า Today', (tester) async {
      await _pump(tester, LensEntrance(child: _bento(_busyDay())));

      expect(find.text('0'), findsNWidgets(2));
      expect(find.text('฿0'), findsOneWidget);
      final before = tester.getRect(_tile('งานวันนี้'));

      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('฿603'), findsOneWidget);
      // จองที่เท่าค่าจริงไว้ตลอด การจัดวางไม่สลับกลางการนับ
      expect(tester.getRect(_tile('งานวันนี้')), before);
    });

    group('ไม่ปล่อยที่ว่าง (แบบ B)', () {
      /// วันที่ไม่มีงานเลยกำหนด กล่องงานจึงเหลือที่ให้ชื่องาน
      TodayDigest calmDay({DateTime? now}) => digest(
        now: now,
        tasks: [
          task('เตรียมสไลด์', end: day(4)),
          task('อ่านเอกสาร', start: day(3), end: day(9)),
        ],
        events: [
          event('พบลูกค้า', start: hm(10, 30), end: hm(12)),
          event('สรุปสปรินต์', start: hm(14), end: hm(15)),
        ],
        subscriptions: [sub('Netflix', next: day(4), price: 419)],
      );

      Finder inTile(String label, String text) => find.descendant(
        of: _tile(label),
        matching: find.text(text),
      );

      /// ไอคอนพื้นหลังของกล่อง — กล่องใหญ่มีไอคอนเดียวกันขนาดเล็กมุมบนด้วย
      Finder mark(String label, IconData icon) => find.descendant(
        of: _tile(label),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Icon &&
              widget.icon == icon &&
              widget.size == TodayWatermark.size,
        ),
      );

      testWidgets('ทุกกล่องมีลูกศรมุมขวาบนบอกว่าแตะได้', (tester) async {
        await _pump(tester, _bento(calmDay()));
        expect(find.byIcon(Icons.arrow_outward_rounded), findsNWidgets(3));

        await _pump(tester, _bento(calmDay(), showCharges: false));
        expect(find.byIcon(Icons.arrow_outward_rounded), findsNWidgets(2));
      });

      testWidgets('กล่องงานบอกชื่องานแรกในที่ว่าง กล่องไม่สูงขึ้น', (
        tester,
      ) async {
        await _pump(tester, _bento(calmDay()));

        expect(inTile('งานวันนี้', 'เตรียมสไลด์'), findsOneWidget);
        final tasks = tester.getRect(_tile('งานวันนี้'));
        final charges = tester.getRect(_tile('ใกล้ตัดเงิน'));
        expect(tasks.bottom, charges.bottom);
        // ชื่องานอยู่ระหว่างไอคอนกับตัวเลข ไม่ทับกัน
        final title = tester.getRect(inTile('งานวันนี้', 'เตรียมสไลด์'));
        final number = tester.getRect(inTile('งานวันนี้', '2'));
        expect(title.bottom, lessThanOrEqualTo(number.top));
      });

      testWidgets('มีป้ายเลยกำหนดกินที่ ชื่องานแรกยังขึ้น', (tester) async {
        await _pump(tester, _bento(_busyDay()));

        expect(find.text('เลยกำหนด 1'), findsOneWidget);
        // งานที่เลยกำหนดเรียงก่อน
        expect(inTile('งานวันนี้', 'ส่งแบบร่าง'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final tasks = tester.getRect(_tile('งานวันนี้'));
        expect(tasks.bottom, tester.getRect(_tile('ใกล้ตัดเงิน')).bottom);
      });

      testWidgets('รายการชื่อยาวไม่ล้น ตัดด้วย …', (tester) async {
        await _pump(
          tester,
          _bento(digest(tasks: [task('ชื่องานที่ยาวมาก' * 6, end: day(4))])),
        );

        expect(tester.takeException(), isNull);
        expect(
          _lines(tester, 'ชื่องานที่ยาวมาก' * 6),
          1,
        );
      });

      testWidgets('กล่องนัดไม่มีแถบเวลาของวัน (อ่านไม่รู้เรื่อง)', (
        tester,
      ) async {
        await _pump(tester, _bento(calmDay()));
        expect(
          find.descendant(
            of: _tile('นัดหมาย'),
            matching: find.byType(CustomPaint),
          ),
          findsNothing,
        );
        // ครึ่งความสูงไม่พอวางรายการนัด
        expect(inTile('นัดหมาย', 'พบลูกค้า'), findsNothing);
      });

      testWidgets('ซ่อน Sub กล่องนัดหน้าตาเดียวกับกล่องงาน ไม่ว่างกลาง', (
        tester,
      ) async {
        await _pump(tester, _bento(calmDay(), showCharges: false));
        expect(tester.takeException(), isNull);

        final tasks = tester.getRect(_tile('งานวันนี้'));
        final events = tester.getRect(_tile('นัดหมาย'));
        expect(events.height, tasks.height);
        // ไอคอนในสี่เหลี่ยมมุมบนซ้ายแบบกล่องงาน
        Rect glyph(String label, IconData icon) => tester.getRect(
          find.descendant(
            of: _tile(label),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Icon && widget.icon == icon && widget.size == 22,
            ),
          ),
        );
        expect(
          glyph('นัดหมาย', Lens.time.icon).top,
          glyph('งานวันนี้', Icons.check_rounded).top,
        );
        // ตัวเลขใหญ่ขนาดเดียวกันแนวเดียวกับกล่องงาน รายการนัดอยู่เหนือตัวเลข
        final eventNumber = tester.getRect(inTile('นัดหมาย', '2'));
        final taskNumber = tester.getRect(inTile('งานวันนี้', '2'));
        expect(eventNumber, taskNumber.translate(events.left - tasks.left, 0));
        final row = tester.getRect(inTile('นัดหมาย', 'พบลูกค้า'));
        expect(row.bottom, lessThan(eventNumber.top));
        // รายการบอกนัดถัดไปแล้ว ไม่มีป้ายซ้ำใต้ชื่อ
        expect(inTile('นัดหมาย', 'ถัดไป 10:30'), findsNothing);

        // ไม่มีนัดเหลือ บอกในที่ของรายการ
        await _pump(
          tester,
          _bento(calmDay(now: at(18)), showCharges: false),
        );
        expect(inTile('นัดหมาย', 'ไม่มีนัดเหลือ'), findsOneWidget);
      });

      for (final showCharges in [true, false]) {
        testWidgets(
          'ไอคอนพื้นหลังขนาดเดียวกันทุกกล่อง มุมขวาล่าง ไม่ทับลูกศร'
          '${showCharges ? '' : ' (ซ่อน Sub)'}',
          (tester) async {
            await _pump(tester, _bento(calmDay(), showCharges: showCharges));

            final tiles = [
              ('งานวันนี้', Lens.space.icon),
              ('นัดหมาย', Lens.time.icon),
              if (showCharges) ('ใกล้ตัดเงิน', Lens.sub.icon),
            ];
            for (final (label, icon) in tiles) {
              final watermark = mark(label, icon);
              expect(watermark, findsOneWidget, reason: label);
              final tile = tester.getRect(_tile(label));
              final rect = tester.getRect(watermark);
              // ล้นมุมขวาล่างเท่ากันทุกกล่อง
              expect(rect.size, const Size.square(TodayWatermark.size));
              expect(rect.right - tile.right, TodayWatermark.bleed);
              expect(rect.bottom - tile.bottom, TodayWatermark.bleed);
              // ส่วนที่เห็นอยู่ใต้วงของลูกศรมุมขวาบน
              final arrow = tester.getRect(
                find
                    .ancestor(
                      of: find.descendant(
                        of: _tile(label),
                        matching: find.byIcon(Icons.arrow_outward_rounded),
                      ),
                      matching: find.byType(Container),
                    )
                    .first,
              );
              expect(
                rect.top,
                greaterThanOrEqualTo(arrow.bottom),
                reason: label,
              );
              expect(tester.widget<Icon>(watermark).color!.a, lessThan(0.1));
            }
          },
        );
      }

      testWidgets('ซ่อน Sub กล่องนัดสูงเท่ากล่องงาน บอกนัดที่ยังไม่จบ', (
        tester,
      ) async {
        await _pump(
          tester,
          _bento(calmDay(now: at(12, 30)), showCharges: false),
        );

        // พบลูกค้าจบไปแล้ว สรุปสปรินต์ยังไม่เริ่ม
        expect(inTile('นัดหมาย', 'พบลูกค้า'), findsNothing);
        expect(inTile('นัดหมาย', 'สรุปสปรินต์'), findsOneWidget);
        expect(inTile('นัดหมาย', '14:00'), findsOneWidget);
        expect(
          tester.getRect(_tile('นัดหมาย')).height,
          tester.getRect(_tile('งานวันนี้')).height,
        );
      });
    });

    group('การ์ดนัดถัดไป', () {
      testWidgets('นัดที่กำลังเกิด มีแถบเวลาที่ผ่านไปและเวลาที่เหลือ', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final next = digest(
          events: [event('ประชุม', start: hm(9), end: hm(23))],
          now: at(18, 10),
        ).nextEvent!;
        await _pump(tester, NextEventCard(next: next, projects: const []));

        expect(find.text('ถึง 23:00'), findsOneWidget);
        expect(find.text('09:00'), findsOneWidget);
        expect(find.text('23:00'), findsOneWidget);
        expect(find.text('เหลือ 4 ชม. 50 นาที'), findsOneWidget);
        // บรรทัดใต้ชื่อนัดเหลือแค่โปรเจกต์ เวลาอยู่ที่แถบแล้ว
        expect(find.textContaining('–'), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('09:00 ถึง 23:00 เหลือ 4 ชม. 50 นาที')),
          findsOneWidget,
        );
        semantics.dispose();
      });

      testWidgets('ไอคอนชนิดของนัดเป็นพื้นหลังทางขวา เหนือแถบความคืบหน้า', (
        tester,
      ) async {
        final next = digest(
          events: [event('ประชุม', start: hm(9), end: hm(23))],
          now: at(18, 10),
        ).nextEvent!;
        await _pump(tester, NextEventCard(next: next, projects: const []));

        final card = tester.getRect(find.byType(NextEventCard));
        // ชนิดเดียวกับไอคอนเล็กบนแถวป้าย (ออนไลน์ = กล้อง) ขนาดเท่า bento
        final rect = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Icon &&
                widget.icon == EventKind.online.icon &&
                widget.size == TodayWatermark.size,
          ),
        );
        // ทั้งตัวอยู่ในการ์ด ชิดขวาแนวเดียวกับป้ายชนิดนัดและเวลาจบ
        final kind = tester.getRect(find.text(EventKind.online.label));
        expect(rect.right, moreOrLessEquals(kind.right));
        expect(rect.right, lessThan(card.right));
        // กลางก้อน "ถึง 23:00 / ชื่อนัด / โปรเจกต์" และเหนือแถบความคืบหน้า
        final block = tester
            .getRect(find.text('ถึง 23:00'))
            .expandToInclude(tester.getRect(find.text('กล่องเข้า')));
        expect(rect.center.dy, moreOrLessEquals(block.center.dy, epsilon: 1));
        expect(rect.bottom, lessThan(tester.getRect(find.text('09:00')).top));
      });

      testWidgets('นัดที่ยังไม่เริ่ม แถบบอกความยาวของนัด', (tester) async {
        final next = digest(
          events: [event('ลูกค้า', start: hm(10, 30), end: hm(12))],
          now: at(8, 12),
        ).nextEvent!;
        await _pump(tester, NextEventCard(next: next, projects: const []));

        expect(find.text('ยาว 1 ชม. 30 นาที'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    for (final dark in [false, true]) {
      testWidgets('ธีม${dark ? 'มืด' : 'สว่าง'} สีของกล่องตาม artboard', (
        tester,
      ) async {
        await _pump(tester, _bento(_busyDay()), dark: dark);
        final t = Theme.of(
          tester.element(find.byType(TodayBento)),
        ).extension<AppTokens>()!;
        Color? fill(String label) => tester
            .widget<Material>(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color;

        expect(fill('งานวันนี้'), spaceAccent.hex);
        expect(fill('ใกล้ตัดเงิน'), subAccent.hex);
        // กล่องนัดหมาย: มืดเป็นพื้นจม สว่างเป็นพื้นขาวมีเงา
        expect(fill('นัดหมาย'), dark ? t.inset : t.surface);
        expect(
          tester.widget<Text>(find.text('2')).style?.color,
          t.inkOf(timeAccent),
        );
        expect(
          tester.widget<Text>(find.text('เลยกำหนด 1')).style?.color,
          t.overdueOnInk,
        );
      });
    }
  });
}
