import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dispose app singletons before the widget test's fake clock is discarded.
void appTestWidgets(String description, WidgetTesterCallback callback) {
  testWidgets(description, (tester) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      var completed = false;
      final reset = getIt.reset().whenComplete(() => completed = true);
      final deadline = Stopwatch()..start();
      while (!completed && deadline.elapsed < const Duration(seconds: 10)) {
        // A null duration flushes microtasks only; Drift also uses Timer.run.
        await tester.pump(Duration.zero);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      expect(completed, isTrue, reason: 'App disposal did not finish in 10s');
      await reset;
    });
    await callback(tester);
  });
}

/// แตะช่องของ [lens] บนแถบล่าง
///
/// แอปเปิดมาที่ Today (ADR-0008) เทสต์ที่ต้องเริ่มจาก Lens อื่นเรียกตัวนี้
/// หลัง splash ใช้ `pump` แทน `pumpAndSettle` เพราะบางจอมีวงหมุนไม่หยุด
Future<void> tapLens(WidgetTester tester, Lens lens) async {
  await tester.tap(
    find.descendant(
      of: find.byType(LensNavBar),
      matching: find.text(lens.label),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}
