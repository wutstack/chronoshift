import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// วันนี้ที่ตรึงไว้ (วันจันทร์)
final _today = DateTime(2026, 8, 24);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  /// แถบสัปดาห์ที่วันที่เปลี่ยนจริงเมื่อแตะหรือปัด แบบที่ DayCubit ทำในแอป
  Future<ValueNotifier<DateTime>> pumpStrip(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    final date = ValueNotifier(DateTime(2026, 8, 26));
    addTearDown(date.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: ValueListenableBuilder(
                valueListenable: date,
                builder: (context, value, _) => WeekStrip(
                  date: value,
                  today: _today,
                  conflictDays: const {},
                  onSelectDate: (day) => date.value = day,
                  onShiftWeek: (weeks) => date.value = DateTime(
                    value.year,
                    value.month,
                    value.day + DateTime.daysPerWeek * weeks,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return date;
  }

  /// ตัวเลขวันในแถบ
  Finder day(String number) =>
      find.descendant(of: find.byType(WeekStrip), matching: find.text(number));

  double x(WidgetTester tester, String number) =>
      tester.getCenter(day(number)).dx;

  /// ก้อนสีของวันที่เลือกในสัปดาห์ที่อยู่กับที่
  Rect pill(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(WeekStrip),
          matching: find.byType(AnimatedPositioned),
        )
        .last,
  );

  testWidgets('พื้นของทุกช่องสูงเต็มช่อง ไม่เหลือแค่เส้นขอบ', (tester) async {
    await pumpStrip(tester);

    final cell = tester.getRect(
      find.ancestor(of: day('24'), matching: find.byType(Column)).first,
    );
    final fills = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(WeekStrip),
            matching: find.byType(DecoratedBox),
          ),
        )
        .where(
          (box) =>
              (box.decoration as BoxDecoration).color ==
              buildLightTheme().extension<AppTokens>()!.surface,
        );
    expect(fills, hasLength(7));
    for (final element in find
        .descendant(
          of: find.byType(WeekStrip),
          matching: find.byType(DecoratedBox),
        )
        .evaluate()) {
      final box = element.widget as DecoratedBox;
      if ((box.decoration as BoxDecoration).color ==
          buildLightTheme().extension<AppTokens>()!.surface) {
        expect(element.size!.height, greaterThanOrEqualTo(cell.height));
      }
    }
  });

  group('ปัดเปลี่ยนสัปดาห์', () {
    testWidgets('ระหว่างลาก แถบเลื่อนตามนิ้วและเห็นสัปดาห์ถัดไปโผล่มา', (
      tester,
    ) async {
      await pumpStrip(tester);
      final rest = x(tester, '26');
      expect(day('31'), findsNothing);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WeekStrip)),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(x(tester, '26'), lessThan(rest - 60));
      expect(x(tester, '26'), greaterThan(rest - 121));
      // วันจันทร์ของสัปดาห์ถัดไปโผล่ทางขวา
      expect(day('31'), findsOneWidget);
      expect(x(tester, '31'), greaterThan(x(tester, '30')));

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('ปล่อยแล้วเลื่อนเข้าที่ต่อจากตำแหน่งนิ้ว ไม่กระโดด', (
      tester,
    ) async {
      final date = await pumpStrip(tester);
      final rest = x(tester, '26');

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WeekStrip)),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      // วันพุธของสัปดาห์ถัดไป ตอนนิ้วยังแตะอยู่
      final held = x(tester, '2');
      await gesture.up();
      // เฟรมแรกหลังปล่อย: สัปดาห์ใหม่อยู่ที่ตำแหน่งที่นิ้วปล่อยไว้
      await tester.pump();

      expect(date.value, DateTime(2026, 9, 2));
      expect((x(tester, '2') - held).abs(), lessThan(40));
      expect(x(tester, '2'), greaterThan(rest));

      await tester.pumpAndSettle();
      expect(x(tester, '2'), moreOrLessEquals(rest));
      expect(day('26'), findsNothing, reason: 'สัปดาห์เดิมเลื่อนพ้นไปแล้ว');
    });

    testWidgets('ลากไม่ถึงเกณฑ์ เด้งกลับที่เดิม', (tester) async {
      final date = await pumpStrip(tester);
      final rest = x(tester, '26');

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WeekStrip)),
      );
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(6, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(day('19'), findsOneWidget, reason: 'สัปดาห์ก่อนหน้าโผล่ทางซ้าย');
      await gesture.up();
      await tester.pumpAndSettle();

      expect(date.value, DateTime(2026, 8, 26));
      expect(x(tester, '26'), moreOrLessEquals(rest));
      expect(day('19'), findsNothing);
    });

    testWidgets('สัปดาห์ที่โผล่มาแตะไม่ได้และไม่อยู่ใน semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpStrip(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WeekStrip)),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(
        find.bySemanticsLabel('วันจันทร์ที่ 31 สิงหาคม 2569'),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel('วันพุธที่ 26 สิงหาคม 2569'),
        findsOneWidget,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      handle.dispose();
    });
  });

  group('วันที่เปลี่ยนจากที่อื่น', () {
    testWidgets('ไปสัปดาห์ก่อนหน้า สัปดาห์ใหม่เลื่อนเข้ามาจากซ้าย', (
      tester,
    ) async {
      final date = await pumpStrip(tester);
      final rest = x(tester, '26');

      date.value = DateTime(2026, 8, 12);
      await tester.pump();
      await tester.pump(motionPage * 0.3);

      expect(x(tester, '12'), lessThan(rest), reason: 'ยังมาไม่ถึงที่');
      expect(day('26'), findsOneWidget, reason: 'สัปดาห์เดิมกำลังออกทางขวา');
      expect(x(tester, '26'), greaterThan(rest));

      await tester.pumpAndSettle();
      expect(x(tester, '12'), moreOrLessEquals(rest));
      expect(day('26'), findsNothing);
    });

    testWidgets(
      'วันในสัปดาห์เดียวกัน แถบอยู่กับที่ ก้อนสีเลื่อนผ่านระหว่างช่อง',
      (tester) async {
        final date = await pumpStrip(tester);
        final from = x(tester, '26');
        final to = x(tester, '29');

        await tester.tap(day('29'));
        await tester.pump();
        await tester.pump(motionNav * 0.1);

        expect(date.value, DateTime(2026, 8, 29));
        expect(x(tester, '26'), from, reason: 'แถบไม่เลื่อน');
        expect(pill(tester).center.dx, inExclusiveRange(from, to));

        await tester.pumpAndSettle();
        expect(pill(tester).center.dx, moreOrLessEquals(to));
      },
    );
  });

  group('ลดการเคลื่อนไหว', () {
    testWidgets('ปล่อยนิ้วแล้วเข้าที่ทันที เปลี่ยนสัปดาห์จากที่อื่นก็ทันที', (
      tester,
    ) async {
      final date = await pumpStrip(tester, reduceMotion: true);
      final rest = x(tester, '26');

      await tester.fling(find.byType(WeekStrip), const Offset(-200, 0), 1000);
      await tester.pump();
      expect(date.value, DateTime(2026, 9, 2));
      expect(x(tester, '2'), moreOrLessEquals(rest));
      expect(day('26'), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);

      date.value = DateTime(2026, 8, 26);
      await tester.pump();
      expect(x(tester, '26'), moreOrLessEquals(rest));
      expect(day('2'), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);

      await tester.tap(day('29'));
      await tester.pump();
      expect(pill(tester).center.dx, moreOrLessEquals(x(tester, '29')));
    });
  });

  testWidgets('ปิดหน้าระหว่างแถบกำลังเลื่อน ไม่มี ticker หรือ error ค้าง', (
    tester,
  ) async {
    final date = await pumpStrip(tester);
    date.value = DateTime(2026, 9, 2);
    await tester.pump();
    await tester.pump(motionPage * 0.3);

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
