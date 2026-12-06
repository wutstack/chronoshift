import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Object trigger,
    bool reduceMotion = false,
    bool slide = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: PageEnter(
            trigger: trigger,
            slide: slide,
            child: const SizedBox(width: 100, height: 40, child: Text('เนื้อ')),
          ),
        ),
      ),
    ),
  );

  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: find.byType(PageEnter),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  /// ตำแหน่งที่เนื้อถูกวาดจริง รวมการขยับของ PageEnter แล้ว
  Rect content(WidgetTester tester) => tester.getRect(find.text('เนื้อ'));

  testWidgets('เปิดครั้งแรกไม่เล่น trigger เดิมวาดใหม่ก็ไม่เล่น', (
    tester,
  ) async {
    await pump(tester, trigger: 1);
    final rest = content(tester);
    expect(opacity(tester), 1);

    await pump(tester, trigger: 1);
    expect(opacity(tester), 1);
    expect(content(tester), rest);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('trigger เปลี่ยนแล้วจางเข้าและขยับขึ้น 12 ตาม motionPage', (
    tester,
  ) async {
    await pump(tester, trigger: 1);
    final rest = content(tester);

    await pump(tester, trigger: 2);
    expect(opacity(tester), 0);
    expect(content(tester), rest.translate(0, PageEnter.offset));

    await tester.pump(motionPage * 0.4);
    expect(opacity(tester), inExclusiveRange(0, 1));
    expect(content(tester).top, inExclusiveRange(rest.top, rest.top + 12));

    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
    expect(content(tester), rest);
  });

  testWidgets(
    'ลดการเคลื่อนไหว trigger เปลี่ยนแล้วเนื้อเต็มที่ที่เดิมในเฟรมเดียว',
    (tester) async {
      await pump(tester, trigger: 1, reduceMotion: true);
      final rest = content(tester);

      await pump(tester, trigger: 2, reduceMotion: true);

      expect(opacity(tester), 1);
      expect(content(tester), rest);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets('ปิดหน้ากลางการเคลื่อนไหว ไม่มี ticker หรือ error ค้าง', (
    tester,
  ) async {
    await pump(tester, trigger: 1);
    await pump(tester, trigger: 2);
    await tester.pump(motionPage * 0.4);
    expect(opacity(tester), inExclusiveRange(0, 1));

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('slide: ค่าถัดไปเลื่อนเข้าจากขวา ค่าก่อนหน้าเลื่อนเข้าจากซ้าย', (
    tester,
  ) async {
    await pump(tester, trigger: DateTime(2026, 8, 24), slide: true);
    final rest = content(tester);

    await pump(tester, trigger: DateTime(2026, 8, 25), slide: true);
    expect(content(tester), rest.translate(PageEnter.slideOffset, 0));
    await tester.pumpAndSettle();
    expect(content(tester), rest);

    await pump(tester, trigger: DateTime(2026, 8, 20), slide: true);
    expect(content(tester), rest.translate(-PageEnter.slideOffset, 0));
    expect(opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(content(tester), rest);
  });

  testWidgets('slide กับค่าที่เทียบกันไม่ได้ ขยับขึ้นแบบปกติ', (tester) async {
    await pump(tester, trigger: Object(), slide: true);
    final rest = content(tester);

    await pump(tester, trigger: Object(), slide: true);
    expect(content(tester), rest.translate(0, PageEnter.offset));
    await tester.pumpAndSettle();
  });
}
