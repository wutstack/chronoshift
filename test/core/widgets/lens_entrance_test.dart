import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// หน้าจำลอง: สามชิ้นที่ไล่ขึ้น กับตัวเลขที่นับขึ้น
  Widget page({
    bool shown = true,
    bool ready = true,
    Object? replay,
    bool reduceMotion = false,
    String number = 'ค้าง 8 งาน',
  }) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: TickerMode(
        enabled: shown,
        child: LensEntrance(
          ready: ready,
          replay: replay,
          child: Align(
            alignment: Alignment.topLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EntranceItem(index: 0, child: CountUpText(number)),
                const EntranceItem(index: 1, child: Text('สอง')),
                const EntranceItem(index: 9, child: Text('ท้าย')),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  List<double> opacities(WidgetTester tester) => [
    for (final rise in tester.widgetList<RiseIn>(find.byType(RiseIn)))
      rise.progress.value,
  ];

  bool settled(WidgetTester tester) =>
      opacities(tester).every((value) => value == 1);

  group('LensEntrance', () {
    testWidgets('เห็นครั้งแรกแล้วไล่ขึ้นทีละชิ้น ตัวเลขนับจากศูนย์', (
      tester,
    ) async {
      await tester.pumpWidget(page());

      expect(opacities(tester), everyElement(0));
      expect(find.text('ค้าง 0 งาน'), findsOneWidget);

      await tester.pump(motionPage ~/ 2);
      final mid = opacities(tester);
      expect(mid.first, greaterThan(mid[1]), reason: 'ชิ้นแรกนำหน้า');
      // ชิ้นที่เกินจำนวนช่องขึ้นพร้อมชิ้นสุดท้าย ไม่รอนาน
      expect(staggerTotal(entranceSlots), const Duration(milliseconds: 500));

      await tester.pumpAndSettle();
      expect(settled(tester), isTrue);
      expect(find.text('ค้าง 8 งาน'), findsOneWidget);
    });

    testWidgets('ข้อมูลยังไม่มา ไม่เล่น — มาถึงแล้วเล่นตอนนั้น', (
      tester,
    ) async {
      await tester.pumpWidget(page(ready: false));
      expect(settled(tester), isTrue);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(page());
      expect(opacities(tester).first, 0);
      await tester.pumpAndSettle();
      expect(settled(tester), isTrue);
    });

    testWidgets('ออกจาก Lens แล้วกลับมา เล่นใหม่ทุกครั้ง', (tester) async {
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      for (var round = 0; round < 2; round++) {
        await tester.pumpWidget(page(shown: false));
        await tester.pump();
        expect(settled(tester), isTrue, reason: 'ซ่อนอยู่ไม่เล่น');

        await tester.pumpWidget(page());
        expect(opacities(tester).first, 0, reason: 'รอบที่ ${round + 1}');
        expect(find.text('ค้าง 0 งาน'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.text('ค้าง 8 งาน'), findsOneWidget);
      }
    });

    testWidgets('replay เปลี่ยนแล้วเล่นใหม่ ค่าเดิมไม่เล่น', (tester) async {
      await tester.pumpWidget(page(replay: 'a'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(page(replay: 'a'));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(page(replay: 'b'));
      expect(opacities(tester).first, 0);
      await tester.pumpAndSettle();
      expect(settled(tester), isTrue);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วทุกอย่างอยู่ที่ค่าจริงตั้งแต่เฟรมแรก', (
      tester,
    ) async {
      await tester.pumpWidget(page(reduceMotion: true));

      expect(settled(tester), isTrue);
      expect(find.text('ค้าง 8 งาน'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(page(shown: false, reduceMotion: true));
      await tester.pumpWidget(page(reduceMotion: true));
      expect(settled(tester), isTrue);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('ปิดหน้าระหว่างที่ยังเล่นไม่เสร็จ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await tester.pumpWidget(page());
      await tester.pump(motionStagger);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('CountUpText', () {
    testWidgets('จองที่เท่าข้อความจริงตลอดการนับ', (tester) async {
      await tester.pumpWidget(page(number: '฿1,800'));
      final counting = tester.getSize(find.byType(CountUpText));

      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(CountUpText)), counting);
      expect(find.text('฿1,800'), findsOneWidget);
    });

    testWidgets('screen reader ได้ยินค่าจริงระหว่างนับ', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(page(number: '฿1,800'));

      expect(find.bySemanticsLabel('฿1,800'), findsOneWidget);
      expect(find.bySemanticsLabel('฿0'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('฿1,800'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('ไม่ได้อยู่ใต้ LensEntrance เป็นข้อความธรรมดา', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              CountUpText('฿1,800'),
              EntranceItem(index: 0, child: Text('ชิ้น')),
            ],
          ),
        ),
      );

      expect(find.text('฿1,800'), findsOneWidget);
      expect(find.byType(RiseIn), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
