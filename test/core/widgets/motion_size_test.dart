import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/motion_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required double height,
    bool reduceMotion = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: MotionSize(
            duration: motionPage,
            curve: curvePage,
            child: SizedBox(width: 100, height: height),
          ),
        ),
      ),
    ),
  );

  double height(WidgetTester tester) =>
      tester.getSize(find.byType(MotionSize)).height;

  testWidgets('ลูกเปลี่ยนขนาดแล้วค่อย ๆ ขยายตาม motionPage', (tester) async {
    await pump(tester, height: 0);
    await pump(tester, height: 200);
    expect(height(tester), 0);

    await tester.pump(motionPage * 0.4);
    expect(height(tester), inExclusiveRange(0, 200));

    await tester.pumpAndSettle();
    expect(height(tester), 200);
  });

  testWidgets('ลดการเคลื่อนไหว ขยายและหดเต็มขนาดในเฟรมเดียวไม่ล้ม', (
    tester,
  ) async {
    await pump(tester, height: 0, reduceMotion: true);

    await pump(tester, height: 200, reduceMotion: true);
    expect(tester.takeException(), isNull);
    expect(height(tester), 200);
    expect(tester.hasRunningAnimations, isFalse);

    await pump(tester, height: 40, reduceMotion: true);
    expect(tester.takeException(), isNull);
    expect(height(tester), 40);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byType(AnimatedSize), findsNothing);
  });

  testWidgets('ปิดหน้ากลางการขยาย ไม่มี ticker หรือ error ค้าง', (
    tester,
  ) async {
    await pump(tester, height: 0);
    await pump(tester, height: 200);
    await tester.pump(motionPage * 0.4);
    expect(height(tester), inExclusiveRange(0, 200));

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
