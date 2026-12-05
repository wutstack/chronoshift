import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_bento.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_heading.dart';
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
  Animation<double> count = kAlwaysCompleteAnimation,
  VoidCallback? onOpenTasks,
  VoidCallback? onOpenEvents,
  VoidCallback? onOpenCharges,
}) => TodayBento(
  digest: digest,
  showCharges: showCharges,
  count: count,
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

    testWidgets('ตัวเลขนับขึ้นจากศูนย์ตามความคืบหน้า', (tester) async {
      final count = AnimationController(vsync: const TestVSync());
      addTearDown(count.dispose);
      await _pump(tester, _bento(_busyDay(), count: count));

      expect(find.text('0'), findsNWidgets(2));
      expect(find.text('฿0'), findsOneWidget);
      final before = tester.getRect(_tile('งานวันนี้'));

      count.value = 0.5;
      await tester.pump();
      expect(find.text('฿302'), findsOneWidget);

      count.value = 1;
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('฿603'), findsOneWidget);
      // วัดความกว้างจากค่าจริง การจัดวางไม่สลับกลางการนับ
      expect(tester.getRect(_tile('งานวันนี้')), before);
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
