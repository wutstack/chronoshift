import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ระยะรวมคือชิ้นแรกบวกระยะห่างของชิ้นที่เหลือ', () {
    expect(staggerTotal(1), motionPage);
    expect(staggerTotal(4), motionPage + motionStagger * 3);
  });

  test('แต่ละชิ้นเริ่มช้ากว่าชิ้นก่อนหน้า ชิ้นที่เกินขึ้นพร้อมชิ้นสุดท้าย', () {
    final parent = AnimationController(
      vsync: const TestVSync(),
      duration: staggerTotal(3),
    );
    addTearDown(parent.dispose);
    final slots = [
      for (var index = 0; index < 5; index++)
        staggerSlot(parent, index, slots: 3),
    ];

    parent.value = 0;
    expect([for (final slot in slots) slot.value], everyElement(0));

    // ชิ้นแรกเริ่มแล้ว ชิ้นที่สองยังไม่ถึงเวลา
    parent.value =
        (motionStagger.inMicroseconds / 2) / staggerTotal(3).inMicroseconds;
    expect(slots[0].value, greaterThan(0));
    expect(slots[1].value, 0);

    // ชิ้นแรกจบที่ motionPage ชิ้นสุดท้ายยังไม่จบ
    parent.value = motionPage.inMicroseconds / staggerTotal(3).inMicroseconds;
    expect(slots[0].value, 1);
    expect(slots[2].value, lessThan(1));
    expect(slots[3].value, slots[2].value);
    expect(slots[4].value, slots[2].value);

    parent.value = 1;
    expect([for (final slot in slots) slot.value], everyElement(1));
  });

  testWidgets('จางและขยับขึ้นตามความคืบหน้า แต่อยู่ใน semantics เสมอ', (
    tester,
  ) async {
    final progress = AnimationController(vsync: const TestVSync());
    addTearDown(progress.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RiseIn(progress: progress, child: const Text('รายการ')),
      ),
    );

    expect(
      tester
          .widget<Transform>(find.byType(Transform))
          .transform
          .getTranslation()
          .y,
      PageEnter.offset,
    );
    expect(find.bySemanticsLabel('รายการ'), findsOneWidget);

    progress.value = 1;
    await tester.pump();
    expect(
      tester
          .widget<Transform>(find.byType(Transform))
          .transform
          .getTranslation()
          .y,
      0,
    );
    semantics.dispose();
  });
}
