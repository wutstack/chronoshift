import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/billing_countdown_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// ชิปนับวันของการ์ดเล็กในหมวดใกล้ตัดเงินบน Today — เดิมอยู่บนการ์ดของ Sub
/// ด้วย ย้ายเทสต์มาเมื่อการ์ดของ Sub เลิกใช้ชิป (pop-bento ticket 09)
void main() {
  final tokens = buildLightTheme().extension<AppTokens>()!;

  Future<void> pumpChip(WidgetTester tester, int days) => tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      home: Scaffold(body: BillingCountdownChip(days: days)),
    ),
  );

  Color chipColorOf(WidgetTester tester) =>
      tester.widget<Text>(find.byType(Text)).style!.color!;

  testWidgets('เลยกำหนด/วันนี้/พรุ่งนี้เป็นสีวิกฤต (≤1 วัน)', (tester) async {
    for (final days in [-3, 0, 1]) {
      await pumpChip(tester, days);

      expect(chipColorOf(tester), tokens.statusOverdueFg, reason: '$days');
    }
  });

  testWidgets('2–5 วันเป็นสีเตือน', (tester) async {
    for (final days in [2, 5]) {
      await pumpChip(tester, days);

      expect(chipColorOf(tester), tokens.statusFutureFg, reason: '$days');
    }
  });

  testWidgets('6 วันขึ้นไปเป็นสีกลาง', (tester) async {
    await pumpChip(tester, 6);

    expect(chipColorOf(tester), tokens.ink2);
  });

  testWidgets('คำบนชิปและคำอ่านบอกระดับด้วยข้อความ ไม่ใช่สีอย่างเดียว', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpChip(tester, -3);
    expect(find.text('เลยกำหนด'), findsOneWidget);
    expect(find.bySemanticsLabel('ถึงกำหนดเร่งด่วน เลยกำหนด'), findsOneWidget);

    await pumpChip(tester, 3);
    expect(find.text('อีก 3 วัน'), findsOneWidget);
    expect(find.bySemanticsLabel('ใกล้ถึงกำหนด อีก 3 วัน'), findsOneWidget);

    await pumpChip(tester, 9);
    expect(find.bySemanticsLabel('อีก 9 วัน'), findsOneWidget);
    semantics.dispose();
  });
}
